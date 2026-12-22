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
import '../../../core/utils/money.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/cashier_list_repository.dart';
import '../../transactions/data/pending_save_store.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../../transactions/domain/new_transaction.dart';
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
  unknownCashier,
  duplicateReceipt,
  other,
}

/// Step 3 (design 10): the values read from the receipt, which the cashier
/// checks and can correct before saving. When the photo stayed unclear, the
/// cashier types them here (style of design 09) and the record is saved for
/// review with the photo. Nothing assumes 20%: the discount type comes from
/// the receipt or the cashier.
class CheckReceiptScreen extends ConsumerStatefulWidget {
  const CheckReceiptScreen({super.key});

  @override
  ConsumerState<CheckReceiptScreen> createState() => _CheckReceiptScreenState();
}

class _CheckReceiptScreenState extends ConsumerState<CheckReceiptScreen> {
  final _formKey = GlobalKey<FormState>();
  final _purchaseKey = GlobalKey();
  final _discountKey = GlobalKey();
  final _typeKey = GlobalKey();
  final _failureKey = GlobalKey();

  // Taken when the screen opens; the flow is cleared once the record is
  // saved, while this page is still closing.
  Cardholder? _cardholder;
  String? _photoPath;
  OcrResult? _ocr;
  bool _typed = false;
  DiscountType? _readType;
  Set<ItemCategory> _readCategories = const {};
  bool _categoriesSuggested = false;

  final _purchase = TextEditingController();
  final _discount = TextEditingController();
  DiscountType? _type;
  Set<ItemCategory> _categories = {};

  bool _submitted = false;
  bool _saving = false;
  bool _retaking = false;
  _SaveFailure? _failure;
  ApiException? _failureError;
  ReceiptCameraFailure? _cameraFailure;

  @override
  void initState() {
    super.initState();
    final flow = ref.read(verificationFlowProvider);
    final valid = flow.valid;
    if (valid == null || !flow.readyToCheck) return;
    _cardholder = valid.cardholder;
    _photoPath = flow.photoPath;
    final ocr = flow.ocr;
    _ocr = ocr;
    _typed = flow.typingValues;
    final suggestion = ocr == null
        ? flow.typedCategories
        : null; // values typed: categories from the unclear photo or store
    final categories = ocr?.categories ?? suggestion?.categories ?? const [];
    _readCategories = categories.toSet();
    _categories = categories.toSet();
    _categoriesSuggested =
        ocr?.categoriesSuggested ?? suggestion?.suggested ?? false;
    if (ocr != null) {
      _readType = DiscountRules.classify(has5: ocr.has5, has20: ocr.has20);
      _type = _readType;
      _purchase.text = Money.toPlain(ocr.purchaseCentavos);
      _discount.text = Money.toPlain(ocr.discountCentavos);
    }
  }

  @override
  void dispose() {
    _purchase.dispose();
    _discount.dispose();
    super.dispose();
  }

  bool get _editable => AppConfig.allowCashierOcrCorrection || _typed;

  int get _purchaseCentavos => Money.parseToCentavos(_purchase.text) ?? 0;
  int get _discountCentavos => Money.parseToCentavos(_discount.text) ?? 0;

  bool get _purchaseChanged =>
      _ocr != null && _purchaseCentavos != _ocr!.purchaseCentavos;
  bool get _discountChanged =>
      _ocr != null && _discountCentavos != _ocr!.discountCentavos;
  bool get _typeChanged => _ocr != null && _type != _readType;
  bool get _categoriesChanged =>
      _categories.length != _readCategories.length ||
      !_categories.containsAll(_readCategories);

  /// Sent as `cashierCorrected`: typed values, or any value changed from
  /// what was read.
  bool get _corrected =>
      _typed ||
      _purchaseChanged ||
      _discountChanged ||
      _typeChanged ||
      _categoriesChanged;

  int get _twentyLines => _ocr?.twentyPercentLineCount ?? 0;

  List<RuleIssue> _issues(Cardholder cardholder) {
    final type = _type;
    return DiscountRules.validate(
      totalCentavos: _purchaseCentavos,
      discountCentavos: _discountCentavos,
      discountType: type,
      twentyPercentLineCount: _twentyLines,
      usedBnpcThisWeekCentavos: cardholder.currentWeekBnpcDiscountCentavos,
      bnpcPortionCentavos: type == null
          ? 0
          : DiscountRules.bnpcPortion(
              type: type,
              discountCentavos: _discountCentavos,
              ocrFivePercentCentavos: _ocr?.fivePercentDiscountCentavos ?? 0,
            ),
      bnpcCapCentavos: cardholder.bnpcWeeklyCapCentavos,
    );
  }

  bool _has(List<RuleIssue> issues, RuleCode code) =>
      issues.any((i) => i.code == code);

  Future<void> _save() async {
    final cardholder = _cardholder;
    final session = ref.read(authSessionProvider);
    final cashier = ref.read(currentCashierProvider);
    if (cardholder == null || session == null || cashier == null) return;

    final issues = _issues(cardholder);
    setState(() {
      _submitted = true;
      _failure = null;
      _failureError = null;
    });
    _formKey.currentState?.validate();
    final type = _type;
    final problem = issues.where((i) => i.blocking).firstOrNull;
    if (problem != null || type == null) {
      _showProblem(problem?.code);
      return;
    }

    final flowNotifier = ref.read(verificationFlowProvider.notifier);
    final draft = NewTransaction(
      cardholder: cardholder,
      establishmentId: session.establishment.id,
      cashierName: cashier.name,
      totalCentavos: _purchaseCentavos,
      discountCentavos: _discountCentavos,
      discountType: type,
      itemCategories: ItemCategory.values.where(_categories.contains).toList(),
      receiptStatus: DiscountRules.statusFor(
        type,
        typedByCashier: _typed,
        twentyPercentLineCount: _twentyLines,
      ),
      cashierCorrected: _corrected,
      // The same ID for every attempt on this receipt.
      clientRequestId: flowNotifier.ensureRequestId(),
      receiptNumber: AppConfig.enableDuplicateReceiptCheck
          ? _ocr?.receiptNumber
          : null,
      receiptImagePath: AppConfig.storeReceiptImage ? _photoPath : null,
    );

    setState(() => _saving = true);
    try {
      final result = await ref
          .read(transactionRepositoryProvider)
          .create(draft);
      final saved = result.transaction;
      // The camera's temporary file: a kept photo was copied to app storage.
      if (_photoPath != saved.receiptImagePath) {
        await deleteQuietly(_photoPath);
      }
      ref.read(transactionsProvider.notifier).addLocal(saved);
      flowNotifier.setSaved(saved, photoPending: result.photoPending);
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
                'UNKNOWN_CASHIER' => _SaveFailure.unknownCashier,
                'DUPLICATE_RECEIPT' => _SaveFailure.duplicateReceipt,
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

  /// Save is at the end of the page, so the value that stops it is brought
  /// into view.
  void _showProblem(RuleCode? code) => scrollIntoView(switch (code) {
    RuleCode.totalMissing => _purchaseKey,
    RuleCode.discountMissing || RuleCode.discountAboveTotal => _discountKey,
    _ => _typeKey,
  });

  /// Opens the camera; a new photo goes back to the preview to be read.
  Future<void> _retake() async {
    setState(() {
      _retaking = true;
      _cameraFailure = null;
    });
    try {
      final path = await ref.read(receiptCameraProvider).takePhoto();
      if (path == null || !mounted) return;
      final old = ref.read(verificationFlowProvider).photoPath;
      ref.read(verificationFlowProvider.notifier).setPhoto(path);
      if (old != path) await deleteQuietly(old);
      if (mounted) context.pop();
    } on ReceiptCameraException catch (e) {
      if (!mounted) return;
      setState(() => _cameraFailure = e.failure);
      scrollIntoView(_failureKey);
    } finally {
      if (mounted) setState(() => _retaking = false);
    }
  }

  void _back() {
    if (_saving || _retaking) return;
    ref.read(verificationFlowProvider.notifier).leaveCheck();
    context.pop();
  }

  void _verifyAnother() {
    unawaited(deleteQuietly(_photoPath));
    ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
    context.go(VerifyRoutes.root);
  }

  void _toggleCategory(ItemCategory c) => setState(
    () => _categories.contains(c) ? _categories.remove(c) : _categories.add(c),
  );

  @override
  Widget build(BuildContext context) {
    final cardholder = _cardholder;
    if (cardholder == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final palette = context.palette;
    final session = ref.watch(authSessionProvider);
    final cashier = ref.watch(currentCashierProvider);

    final issues = _issues(cardholder);
    final type = _type;
    final status = type == null
        ? null
        : DiscountRules.statusFor(
            type,
            typedByCashier: _typed,
            twentyPercentLineCount: _twentyLines,
          );
    final reviewReasons = [
      if (type == DiscountType.mixed) l10n.checkNeedsReviewMixed,
      if (_twentyLines > 1) l10n.checkNeedsReviewMultiple,
    ];
    final busy = _saving || _retaking;
    final enabled = _editable && !busy;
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
        body: Form(
          key: _formKey,
          autovalidateMode: _submitted
              ? AutovalidateMode.always
              : AutovalidateMode.disabled,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The page title already says "Check before saving".
              StatusBanner(tone: BannerTone.info, message: l10n.checkBody),
              if (_typed) ...[
                const SizedBox(height: 12),
                StatusBanner(
                  tone: BannerTone.warning,
                  icon: Icons.keyboard_outlined,
                  title: l10n.checkTypedTitle,
                  message: l10n.checkTypedBody,
                ),
              ],
              if (status == ReceiptStatus.needsReview &&
                  reviewReasons.isNotEmpty) ...[
                const SizedBox(height: 12),
                StatusBanner(
                  tone: BannerTone.warning,
                  icon: Icons.flag_outlined,
                  title: l10n.checkNeedsReviewTitle,
                  message: reviewReasons.join(' '),
                ),
              ],
              if (_has(issues, RuleCode.bnpcCap)) ...[
                const SizedBox(height: 12),
                StatusBanner(
                  tone: BannerTone.info,
                  title: l10n.flagOverBnpcCap,
                  message: l10n.checkBnpcBody(
                    Money.format(
                      cardholder.bnpcWeeklyCapCentavos ??
                          DiscountRules.bnpcWeeklyCapCentavos,
                    ),
                    Money.format(cardholder.currentWeekBnpcDiscountCentavos),
                  ),
                ),
              ],
              if (_submitted && _has(issues, RuleCode.singleCard)) ...[
                const SizedBox(height: 12),
                StatusBanner(
                  tone: BannerTone.error,
                  title: l10n.checkErrorTitle,
                  message: l10n.ruleSingleCard,
                  liveRegion: true,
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
                    AmountField(
                      key: _purchaseKey,
                      label: l10n.labelPurchase,
                      controller: _purchase,
                      enabled: enabled,
                      helper: _ocr?.purchaseEstimated == true
                          ? l10n.checkPurchaseEstimated
                          : l10n.checkPurchaseHelper,
                      labelTrailing: _purchaseChanged
                          ? const ChangedMarker()
                          : null,
                      validator: (_) => _has(issues, RuleCode.totalMissing)
                          ? l10n.ruleTotalMissing
                          : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 16),
                    AmountField(
                      key: _discountKey,
                      label: l10n.labelDiscount,
                      controller: _discount,
                      enabled: enabled,
                      helper: l10n.checkDiscountHelper,
                      textInputAction: TextInputAction.done,
                      labelTrailing: _discountChanged
                          ? const ChangedMarker()
                          : null,
                      validator: (_) {
                        if (_has(issues, RuleCode.discountMissing)) {
                          return l10n.ruleDiscountMissing;
                        }
                        if (_has(issues, RuleCode.discountAboveTotal)) {
                          return l10n.ruleDiscountAboveTotal;
                        }
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 20),
                    _ChoiceGroup(
                      key: _typeKey,
                      label: l10n.labelDiscountType,
                      changed: _typeChanged,
                      error: _submitted && type == null
                          ? l10n.ruleDiscountTypeMissing
                          : null,
                      children: [
                        for (final t in DiscountType.values)
                          SelectChip(
                            label: l10n.discountType(t),
                            selected: type == t,
                            exclusive: true,
                            onTap: enabled
                                ? () => setState(() => _type = t)
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _ChoiceGroup(
                      label: l10n.labelCategories,
                      changed: _categoriesChanged,
                      helper: _readCategories.isEmpty
                          ? null
                          : _categoriesSuggested
                          ? l10n.checkCategoriesSuggested
                          : l10n.checkCategoriesFromReceipt,
                      children: [
                        for (final c in ItemCategory.values)
                          SelectChip(
                            label: l10n.category(c),
                            selected: _categories.contains(c),
                            onTap: enabled ? () => _toggleCategory(c) : null,
                          ),
                      ],
                    ),
                    const CardDivider(),
                    KeyValueRow(
                      label: l10n.labelCashier,
                      value: cashier?.name ?? l10n.notSet,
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
              if (_photoPath != null) ...[
                const SizedBox(height: 16),
                _PhotoCard(path: _photoPath!),
              ],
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
                      onChangeCashier: () =>
                          unawaited(context.push('/select-cashier')),
                      onVerifyAnother: _verifyAnother,
                    ),
                  ],
                  if (_cameraFailure != null) ...[
                    const SizedBox(height: 16),
                    StatusBanner(
                      tone: BannerTone.error,
                      icon: Icons.no_photography_outlined,
                      title: l10n.captureCameraTitle,
                      message:
                          _cameraFailure == ReceiptCameraFailure.accessDenied
                          ? l10n.captureCameraDenied
                          : l10n.captureCameraFailed,
                      liveRegion: true,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: l10n.checkSave,
                icon: Icons.save_outlined,
                loading: _saving,
                loadingLabel: l10n.checkSaving,
                onPressed: _retaking ? null : _save,
              ),
              const SizedBox(height: 12),
              OutlinedAppButton(
                label: l10n.retakePhoto,
                icon: Icons.photo_camera_outlined,
                onPressed: busy ? null : _retake,
              ),
              if (!_editable) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.valuesAsRead,
                  style: AppTextStyles.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A labelled group of chips, with an optional helper line, a "Changed by
/// cashier" marker and an error line (icon and words, not color alone).
class _ChoiceGroup extends StatelessWidget {
  const _ChoiceGroup({
    super.key,
    required this.label,
    required this.children,
    this.changed = false,
    this.helper,
    this.error,
  });

  final String label;
  final List<Widget> children;
  final bool changed;
  final String? helper;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(header: true, child: FieldLabel(label)),
            if (changed) const ChangedMarker(),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: children),
        if (helper != null) ...[
          const SizedBox(height: 8),
          Text(
            helper!,
            style: AppTextStyles.caption.copyWith(color: palette.textSecondary),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error, size: 20, color: palette.error),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    error!,
                    style: AppTextStyles.body.copyWith(color: palette.error),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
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
                  AppConfig.storeReceiptImage
                      ? l10n.checkPhotoAttached
                      : l10n.checkPhotoValuesOnly,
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
    required this.onChangeCashier,
    required this.onVerifyAnother,
  });

  final _SaveFailure failure;
  final ApiException? error;
  final VoidCallback onChangeCashier;
  final VoidCallback onVerifyAnother;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (IconData icon, String message, Widget? action) = switch (failure) {
      _SaveFailure.offline => (Icons.wifi_off, l10n.saveOfflineBody, null),
      _SaveFailure.cardExpired => (
        Icons.event_busy,
        l10n.saveCardExpired,
        _ActionButton(
          label: l10n.resultVerifyAnother,
          onPressed: onVerifyAnother,
        ),
      ),
      _SaveFailure.cardNotValid => (
        Icons.block,
        l10n.saveCardNotValid,
        _ActionButton(
          label: l10n.resultVerifyAnother,
          onPressed: onVerifyAnother,
        ),
      ),
      _SaveFailure.unknownCashier => (
        Icons.person_off_outlined,
        l10n.saveUnknownCashier,
        _ActionButton(label: l10n.changeCashier, onPressed: onChangeCashier),
      ),
      _SaveFailure.duplicateReceipt => (
        Icons.content_copy,
        l10n.saveDuplicateReceipt,
        null,
      ),
      _SaveFailure.other => (
        Icons.error,
        error == null ? l10n.errorGeneric : l10n.apiError(error!),
        null,
      ),
    };
    return StatusBanner(
      tone: BannerTone.error,
      icon: icon,
      title: l10n.saveFailedTitle,
      message: message,
      action: action,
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
