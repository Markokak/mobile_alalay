import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/current_cashier.dart';
import '../../transactions/data/pending_save_store.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../../transactions/domain/new_transaction.dart';
import '../../transactions/presentation/widgets/transaction_values.dart';
import '../../verify/domain/cardholder.dart';
import '../../verify/presentation/verification_flow.dart';
import '../data/receipt_camera.dart';
import '../domain/discount_rules.dart';
import '../domain/ocr_result.dart';
import 'widgets/receipt_widgets.dart';

/// Why the last save did not go through.
enum _SaveFailure {
  offline,
  cardExpired,
  cardNotValid,
  duplicateReceipt,
  photo,
  other,
}

/// Step 3 (design 10): the values read from the receipt. The cashier compares
/// them with the paper receipt and saves, or rescans when one is wrong;
/// nothing can be typed. The receipt is saved for review when it has both 5%
/// and 20%, when it is still unclear after a rescan, or when the cashier says
/// that the values are still wrong after a rescan. A value that was not read
/// stays empty.
class CheckReceiptScreen extends ConsumerStatefulWidget {
  const CheckReceiptScreen({super.key});

  @override
  ConsumerState<CheckReceiptScreen> createState() => _CheckReceiptScreenState();
}

class _CheckReceiptScreenState extends ConsumerState<CheckReceiptScreen> {
  final _failureKey = GlobalKey();

  // Taken when the screen opens; the flow is cleared once the record is
  // saved, while this page is still closing.
  Cardholder? _cardholder;
  late final String _photoPath;
  late final String _clientRequestId;
  late final OcrResult _read;
  late final DiscountType? _type;
  late final bool _unclear;
  late final bool _rescanned;

  /// The cashier reported the values as wrong after a rescan. Stays on, so
  /// saving again after a lost connection sends the same report.
  bool _stillWrong = false;

  bool _saving = false;
  bool _rescanning = false;
  _SaveFailure? _failure;
  ApiException? _failureError;
  ReceiptCameraFailure? _cameraFailure;

  @override
  void initState() {
    super.initState();
    final flow = ref.read(verificationFlowProvider);
    final read = flow.ocr;
    final path = flow.photoPath;
    final requestId = flow.clientRequestId;
    if (read == null || path == null || requestId == null) return;
    _cardholder = flow.valid?.cardholder;
    _photoPath = path;
    _clientRequestId = requestId;
    _read = read;
    _type = DiscountRules.classify(has5: read.has5, has20: read.has20);
    _unclear = flow.unclear != null;
    _rescanned = flow.rescanned;
  }

  bool get _mixed => _type == DiscountType.mixed;

  /// Saves the values as read, with the reasons for a review, if any.
  Future<void> _save() async {
    final cardholder = _cardholder;
    final session = ref.read(authSessionProvider);
    final cashier = ref.read(currentCashierProvider);
    if (cardholder == null || session == null || cashier == null) return;

    final flow = ref.read(verificationFlowProvider.notifier);
    final draft = NewTransaction(
      cardholder: cardholder,
      establishmentId: session.establishment.id,
      cashierName: cashier,
      totalCentavos: _read.purchaseCentavos,
      discountCentavos: _read.discountCentavos,
      discountType: _type,
      itemCategories: _read.categories,
      reviewReasons: [
        if (_unclear) ReviewReason.unclear,
        if (_stillWrong) ReviewReason.wrongValues,
      ],
      // The same ID for every attempt on this receipt.
      clientRequestId: _clientRequestId,
      receiptNumber: _read.receiptNumber,
      receiptImagePath: _photoPath,
    );

    setState(() {
      _saving = true;
      _failure = null;
      _failureError = null;
    });
    try {
      final saved = await ref.read(transactionRepositoryProvider).create(draft);
      await deleteQuietly(_photoPath);
      ref.read(transactionsProvider.notifier).addLocal(saved);
      flow.setSaved(saved);
      if (mounted) context.go(VerifyRoutes.saved);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _failureError = e;
        _failure = e.isConnectivity
            ? _SaveFailure.offline
            : switch (e.code) {
                'CARD_EXPIRED' => _SaveFailure.cardExpired,
                'CARD_NOT_VALID' => _SaveFailure.cardNotValid,
                'DUPLICATE_RECEIPT' => _SaveFailure.duplicateReceipt,
                'IMAGE_REQUIRED' ||
                'UNSUPPORTED_IMAGE' ||
                'FILE_TOO_LARGE' ||
                'UPLOAD_ERROR' => _SaveFailure.photo,
                _ => _SaveFailure.other,
              };
      });
      scrollIntoView(_failureKey);
    } on Object {
      if (!mounted) return;
      setState(() => _failure = _SaveFailure.other);
      scrollIntoView(_failureKey);
    } finally {
      if (mounted) {
        // The card result page under this one offers an unconfirmed save.
        ref.invalidate(pendingSaveForCardProvider);
        setState(() => _saving = false);
      }
    }
  }

  /// Asks first: no amounts are shown or counted for this receipt until
  /// staff have checked it.
  Future<void> _saveStillWrong() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.checkWrongTitle),
        content: Text(l10n.checkWrongBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.checkSaveForReview),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _stillWrong = true);
    await _save();
  }

  /// Opens the camera; the new photo goes to the preview to be read.
  Future<void> _rescan() async {
    setState(() {
      _rescanning = true;
      _cameraFailure = null;
    });
    try {
      final path = await ref.read(receiptCameraProvider).takePhoto();
      if (path == null || !mounted) return;
      ref.read(verificationFlowProvider.notifier).setPhoto(path);
      if (_photoPath != path) await deleteQuietly(_photoPath);
      if (mounted) context.pop();
    } on ReceiptCameraException catch (e) {
      if (!mounted) return;
      setState(() => _cameraFailure = e.failure);
      scrollIntoView(_failureKey);
    } finally {
      if (mounted) setState(() => _rescanning = false);
    }
  }

  void _back() {
    if (_saving || _rescanning) return;
    context.pop();
  }

  void _verifyAnother() {
    unawaited(deleteQuietly(_photoPath));
    ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
    context.go(VerifyRoutes.root);
  }

  @override
  Widget build(BuildContext context) {
    final cardholder = _cardholder;
    if (cardholder == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final session = ref.watch(authSessionProvider);
    final cashier = ref.watch(currentCashierProvider);

    final forReview = _unclear || _mixed || _stillWrong;
    final busy = _saving || _rescanning;
    final masked = IdMasker.mask(cardholder.idNumber);
    final name = AppConfig.showCardholderName ? cardholder.displayName : null;
    final establishment = session?.establishment;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppScaffold(
        title: l10n.checkTitle,
        onBack: _back,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The page title already says "Check before saving".
            StatusBanner(tone: BannerTone.info, message: l10n.checkBody),
            if (forReview) ...[
              const SizedBox(height: 12),
              StatusBanner(
                tone: BannerTone.warning,
                icon: Icons.fact_check_outlined,
                title: l10n.checkNeedsReviewTitle,
                message: [
                  if (_mixed) l10n.reviewMixed,
                  if (_unclear) l10n.checkUnclearBody,
                  if (_stillWrong) l10n.reviewWrongValues,
                ].join(' '),
              ),
            ],
            const SizedBox(height: 16),
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (name != null)
                    KeyValueRow(label: l10n.resultCardholder, value: name),
                  KeyValueRow(
                    label: l10n.resultCardType,
                    valueWidget: CardTypeBadge(cardType: cardholder.cardType),
                  ),
                  KeyValueRow(
                    label: l10n.resultCardNumber,
                    value: masked,
                    semanticValue: l10n.maskedNumberSemantics(
                      IdMasker.visibleTail(masked),
                    ),
                  ),
                  const CardDivider(),
                  TransactionValues(
                    totalCentavos: _read.purchaseCentavos,
                    discountCentavos: _read.discountCentavos,
                    discountType: _type,
                    categories: _read.categories,
                    unknown: l10n.valueNotRead,
                  ),
                  const SizedBox(height: 6),
                  _Note(l10n.checkPurchaseHelper),
                  if (_read.categoriesSuggested) ...[
                    const SizedBox(height: 6),
                    _Note(l10n.checkCategoriesSuggested),
                  ],
                  const CardDivider(),
                  KeyValueRow(
                    label: l10n.labelCashier,
                    value: cashier ?? l10n.notSet,
                  ),
                  if (establishment != null)
                    KeyValueRow(
                      label: l10n.labelEstablishment,
                      value: establishment.branch.isEmpty
                          ? establishment.name
                          : '${establishment.name} · ${establishment.branch}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _PhotoCard(path: _photoPath),
            // Beside the buttons that failed, not at the top of the page.
            Column(
              key: _failureKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_failure != null) ...[
                  const SizedBox(height: 16),
                  _SaveFailureBanner(
                    failure: _failure!,
                    error: _failureError,
                    onVerifyAnother: _verifyAnother,
                  ),
                ],
                if (_cameraFailure != null) ...[
                  const SizedBox(height: 16),
                  StatusBanner(
                    tone: BannerTone.error,
                    icon: Icons.no_photography_outlined,
                    title: l10n.captureCameraTitle,
                    message: _cameraFailure == ReceiptCameraFailure.accessDenied
                        ? l10n.captureCameraDenied
                        : l10n.captureCameraFailed,
                    liveRegion: true,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: forReview ? l10n.checkSaveForReview : l10n.checkSave,
              icon: Icons.save_outlined,
              loading: _saving,
              loadingLabel: l10n.checkSaving,
              onPressed: _rescanning ? null : _save,
            ),
            const SizedBox(height: 12),
            OutlinedAppButton(
              label: l10n.rescanReceipt,
              icon: Icons.photo_camera_outlined,
              onPressed: busy ? null : _rescan,
            ),
            // An unclear receipt is saved for review anyway.
            if (_rescanned && !_unclear && !_stillWrong) ...[
              const SizedBox(height: 12),
              OutlinedAppButton(
                label: l10n.checkStillWrong,
                icon: Icons.fact_check_outlined,
                onPressed: busy ? null : _saveStillWrong,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small line under the values.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTextStyles.caption.copyWith(
      color: context.palette.textSecondary,
    ),
  );
}

/// The photo that is saved with the record, to compare the values with.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return InfoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDimens.radiusInput),
              child: SizedBox(
                width: 64,
                height: 86,
                child: ColoredBox(
                  color: palette.tint,
                  child: ReceiptPhotoImage(path: path, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.checkPhotoTitle,
                  style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.checkPhotoAttached,
                  style: AppTextStyles.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppDimens.minTapTarget,
                      AppDimens.minTapTarget,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => showReceiptPhotoDialog(context, path),
                  icon: const Icon(Icons.zoom_in),
                  label: Text(l10n.checkViewPhoto),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What went wrong with the save, and what the cashier can do next. After a
/// lost connection the same receipt can be saved again safely.
class _SaveFailureBanner extends StatelessWidget {
  const _SaveFailureBanner({
    required this.failure,
    required this.error,
    required this.onVerifyAnother,
  });

  final _SaveFailure failure;
  final ApiException? error;
  final VoidCallback onVerifyAnother;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (IconData icon, String message) = switch (failure) {
      _SaveFailure.offline => (Icons.wifi_off, l10n.saveOfflineBody),
      _SaveFailure.cardExpired => (Icons.event_busy, l10n.saveCardExpired),
      _SaveFailure.cardNotValid => (Icons.block, l10n.saveCardNotValid),
      _SaveFailure.duplicateReceipt => (
        Icons.content_copy,
        l10n.saveDuplicateReceipt,
      ),
      _SaveFailure.photo => (
        Icons.no_photography_outlined,
        l10n.savePhotoProblem,
      ),
      _SaveFailure.other => (
        Icons.error,
        error == null ? l10n.errorGeneric : l10n.apiError(error!),
      ),
    };
    final cardRefused =
        failure == _SaveFailure.cardExpired ||
        failure == _SaveFailure.cardNotValid;
    return StatusBanner(
      tone: BannerTone.error,
      icon: icon,
      title: l10n.saveFailedTitle,
      message: message,
      action: cardRefused
          ? _ActionButton(
              label: l10n.resultVerifyAnother,
              onPressed: onVerifyAnother,
            )
          : null,
      liveRegion: true,
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(AppDimens.minTapTarget, AppDimens.minTapTarget),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      foregroundColor: context.palette.error,
      textStyle: AppTextStyles.label.copyWith(
        fontSize: 16,
        decoration: TextDecoration.underline,
      ),
    ),
    onPressed: onPressed,
    child: Text(label),
  );
}
