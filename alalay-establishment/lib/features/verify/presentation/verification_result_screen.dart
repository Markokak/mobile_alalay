import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../receipt/data/receipt_camera.dart';
import '../../receipt/domain/discount_rules.dart';
import '../../transactions/data/pending_save_store.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/pending_save.dart';
import '../data/card_registry_repository.dart';
import '../domain/cardholder.dart';
import '../domain/verification_result.dart';
import 'verification_flow.dart';

/// Result of a card check (designs 06 valid, 07 expired, 08 not found; and
/// inactive, unreadable and no connection in the same style). Only a valid
/// card can continue. Card numbers are always masked here.
///
/// When an earlier save for the same card was never confirmed, the cashier
/// finishes or removes that one first, so one receipt is never recorded
/// twice.
class VerificationResultScreen extends ConsumerStatefulWidget {
  const VerificationResultScreen({super.key});

  @override
  ConsumerState<VerificationResultScreen> createState() =>
      _VerificationResultScreenState();
}

class _VerificationResultScreenState
    extends ConsumerState<VerificationResultScreen> {
  bool _retrying = false;
  bool _finishing = false;
  Object? _finishError;
  final _finishErrorKey = GlobalKey();

  void _restart(VerifyMode mode) {
    if (_finishing) return;
    ref.read(verificationFlowProvider.notifier).reset(mode: mode);
    context.go(VerifyRoutes.root);
  }

  void _continue() {
    ref.read(verificationFlowProvider.notifier).startReceipt();
    unawaited(context.push(VerifyRoutes.capture));
  }

  /// Sends the unconfirmed save again with its own `clientRequestId`. The
  /// server records it, or returns the record it already has.
  Future<void> _finish(PendingSave save, Valid valid) async {
    final flow = ref.read(verificationFlowProvider.notifier);
    final transactions = ref.read(transactionsProvider.notifier);
    final cameraPhoto = ref.read(verificationFlowProvider).photoPath;
    setState(() {
      _finishing = true;
      _finishError = null;
    });
    try {
      final result = await ref
          .read(transactionRepositoryProvider)
          .create(save.toDraft(valid.cardholder));
      transactions.addLocal(result.transaction);
      unawaited(deleteQuietly(cameraPhoto));
      if (!mounted) return;
      flow.setSaved(result.transaction, photoPending: result.photoPending);
      context.go(VerifyRoutes.saved);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _finishError = e);
      // At large text the button is far below the message.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final message = _finishErrorKey.currentContext;
        if (message == null) return;
        unawaited(
          Scrollable.ensureVisible(
            message,
            alignment: 0.1,
            duration: const Duration(milliseconds: 200),
          ),
        );
      });
    } finally {
      if (mounted) {
        ref.invalidate(pendingSaveForCardProvider);
        setState(() => _finishing = false);
      }
    }
  }

  /// The sale was cancelled: forget the save after asking.
  Future<void> _remove(PendingSave save, Valid valid) async {
    final l10n = context.l10n;
    final palette = context.palette;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.unconfirmedRemoveTitle),
        content: Text(l10n.unconfirmedRemoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: palette.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.unconfirmedRemoveConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final cameraPhoto = ref.read(verificationFlowProvider).photoPath;
    await ref
        .read(pendingSaveStoreProvider)
        .remove(save.establishmentId, save.clientRequestId);
    unawaited(deleteQuietly(cameraPhoto));
    if (!mounted) return;
    // The next receipt is a new one and gets its own clientRequestId.
    ref.read(verificationFlowProvider.notifier).setResult(valid);
    ref.invalidate(pendingSaveForCardProvider);
    setState(() => _finishError = null);
  }

  String _finishMessage(AppLocalizations l10n, Object error) {
    if (error is! ApiException) return l10n.errorGeneric;
    if (error.isConnectivity) return l10n.unconfirmedOffline;
    return switch (error.code) {
      'CARD_EXPIRED' => l10n.saveCardExpired,
      'CARD_NOT_VALID' => l10n.saveCardNotValid,
      'UNKNOWN_CASHIER' => l10n.unconfirmedUnknownCashier,
      'DUPLICATE_RECEIPT' => l10n.saveDuplicateReceipt,
      _ => l10n.apiError(error),
    };
  }

  /// Checks the same number again after a connection problem.
  Future<void> _retry(String idNumber) async {
    setState(() => _retrying = true);
    try {
      final result = await ref
          .read(cardRegistryRepositoryProvider)
          .verify(idNumber);
      ref.read(verificationFlowProvider.notifier).setResult(result);
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final result = ref.watch(verificationFlowProvider.select((s) => s.result));
    if (result == null) return const SizedBox.shrink();
    final lookUp = result is Valid
        ? ref.watch(pendingSaveForCardProvider(result))
        : null;
    final unconfirmed = lookUp?.value;
    final finishError = _finishError;

    final scanOrType = Row(
      children: [
        Expanded(
          child: OutlinedAppButton(
            label: l10n.resultScanAgain,
            icon: Icons.qr_code_scanner,
            onPressed: () => _restart(VerifyMode.scan),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedAppButton(
            label: l10n.resultEnterId,
            icon: Icons.keyboard_outlined,
            onPressed: () => _restart(VerifyMode.manual),
          ),
        ),
      ],
    );
    final verifyAnother = PrimaryButton(
      label: l10n.resultVerifyAnother,
      icon: Icons.qr_code_scanner,
      onPressed: () => _restart(VerifyMode.scan),
    );

    final (Widget body, Widget bottom) = switch (result) {
      final Valid valid => (
        _ValidBody(
          cardholder: valid.cardholder,
          unconfirmed: unconfirmed,
          finishError: finishError == null
              ? null
              : _finishMessage(l10n, finishError),
          finishErrorKey: _finishErrorKey,
        ),
        unconfirmed == null
            ? PrimaryButton(
                label: l10n.resultContinue,
                icon: Icons.arrow_forward,
                // Not before it is known that nothing waits for this card.
                onPressed: lookUp!.isLoading ? null : _continue,
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PrimaryButton(
                    label: l10n.unconfirmedFinish,
                    icon: Icons.save_outlined,
                    loading: _finishing,
                    loadingLabel: l10n.checkSaving,
                    onPressed: () => _finish(unconfirmed, valid),
                  ),
                  const SizedBox(height: 10),
                  OutlinedAppButton(
                    label: l10n.unconfirmedRemove,
                    icon: Icons.delete_outline,
                    onPressed: _finishing
                        ? null
                        : () => _remove(unconfirmed, valid),
                  ),
                ],
              ),
      ),
      Invalid(reason: InvalidReason.expired) => (
        _InvalidBody(
          result: result,
          tone: BannerTone.error,
          icon: Icons.close,
          title: l10n.resultExpiredTitle,
          message: l10n.resultExpiredBody,
        ),
        verifyAnother,
      ),
      Invalid(reason: InvalidReason.inactive) => (
        _InvalidBody(
          result: result,
          tone: BannerTone.error,
          icon: Icons.remove,
          title: l10n.resultInactiveTitle,
          message: l10n.resultInactiveBody,
        ),
        verifyAnother,
      ),
      Invalid(reason: InvalidReason.notFound) => (
        _InvalidBody(
          result: result,
          tone: BannerTone.warning,
          icon: Icons.priority_high,
          title: l10n.resultNotFoundTitle,
          message: l10n.resultNotFoundBody,
        ),
        scanOrType,
      ),
      Invalid(reason: InvalidReason.unreadable) => (
        _InvalidBody(
          result: result,
          tone: BannerTone.warning,
          icon: Icons.qr_code_2,
          title: l10n.resultUnreadableTitle,
          message: l10n.resultUnreadableBody,
        ),
        scanOrType,
      ),
      Invalid(reason: InvalidReason.networkError, :final retryIdNumber) => (
        _InvalidBody(
          result: result,
          tone: BannerTone.warning,
          icon: Icons.wifi_off,
          title: l10n.resultNetworkTitle,
          message: l10n.errorNetwork,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (retryIdNumber != null) ...[
              PrimaryButton(
                label: l10n.tryAgain,
                icon: Icons.refresh,
                loading: _retrying,
                loadingLabel: l10n.verifyChecking,
                onPressed: () => _retry(retryIdNumber),
              ),
              const SizedBox(height: 10),
            ],
            scanOrType,
          ],
        ),
      ),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _restart(VerifyMode.scan);
      },
      child: AppScaffold(
        title: l10n.resultTitle,
        onBack: () => _restart(VerifyMode.scan),
        body: body,
        bottom: bottom,
      ),
    );
  }
}

class _ValidBody extends StatelessWidget {
  const _ValidBody({
    required this.cardholder,
    this.unconfirmed,
    this.finishError,
    this.finishErrorKey,
  });

  final Cardholder cardholder;

  /// An earlier save for this card that the server never confirmed.
  final PendingSave? unconfirmed;

  /// Why finishing [unconfirmed] did not work.
  final String? finishError;
  final Key? finishErrorKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final masked = IdMasker.mask(cardholder.idNumber);
    final cap =
        cardholder.bnpcWeeklyCapCentavos ?? DiscountRules.bnpcWeeklyCapCentavos;
    final name = cardholder.displayName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultBanner(
          tone: BannerTone.success,
          icon: Icons.check,
          title: l10n.resultValidTitle,
          // Not "you can continue" while an earlier save must come first.
          message: unconfirmed == null ? l10n.resultValidBody : null,
        ),
        if (finishError != null) ...[
          const SizedBox(height: 12),
          StatusBanner(
            key: finishErrorKey,
            tone: BannerTone.error,
            title: l10n.saveFailedTitle,
            message: finishError,
            liveRegion: true,
          ),
        ],
        if (unconfirmed case final save?) ...[
          const SizedBox(height: 12),
          _UnconfirmedSave(save: save),
        ],
        const SizedBox(height: 16),
        InfoCard(
          child: Column(
            children: [
              if (AppConfig.showCardholderName && name != null) ...[
                KeyValueRow(label: l10n.resultCardholder, value: name),
                const CardDivider(space: 8),
              ],
              KeyValueRow(
                label: l10n.resultCardType,
                valueWidget: CardTypeBadge(cardType: cardholder.cardType),
              ),
              const CardDivider(space: 8),
              KeyValueRow(
                label: l10n.resultCardNumber,
                value: masked,
                semanticValue: l10n.maskedNumberSemantics(
                  IdMasker.visibleTail(masked),
                ),
              ),
              const CardDivider(space: 8),
              KeyValueRow(
                label: l10n.resultValidUntil,
                value: cardholder.expiryDate == null
                    ? l10n.resultNoExpiry
                    : ManilaTime.calendarDate(cardholder.expiryDate!),
              ),
              if (cardholder.barangay.isNotEmpty) ...[
                const CardDivider(space: 8),
                KeyValueRow(
                  label: l10n.resultBarangay,
                  value: cardholder.barangay,
                ),
              ],
              const CardDivider(space: 8),
              KeyValueRow(
                label: l10n.resultBnpcUsed,
                value: l10n.resultBnpcUsedValue(
                  Money.format(cardholder.currentWeekBnpcDiscountCentavos),
                  Money.format(cap),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// What the unconfirmed save holds, so the cashier can recognize the sale.
class _UnconfirmedSave extends StatelessWidget {
  const _UnconfirmedSave({required this.save});

  final PendingSave save;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatusBanner(
          tone: BannerTone.warning,
          icon: Icons.sync_problem,
          title: l10n.unconfirmedTitle,
          message: l10n.unconfirmedBody,
          liveRegion: true,
        ),
        const SizedBox(height: 12),
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(
                label: l10n.labelPurchase,
                value: Money.format(save.totalCentavos),
              ),
              KeyValueRow(
                label: l10n.labelDiscount,
                value: Money.format(save.discountCentavos),
              ),
              KeyValueRow(
                label: l10n.labelDiscountType,
                value: l10n.discountType(save.discountType),
              ),
              KeyValueRow(
                label: l10n.labelDateTime,
                value: ManilaTime.dateTime(save.startedAt),
              ),
              KeyValueRow(label: l10n.labelCashier, value: save.cashierName),
            ],
          ),
        ),
      ],
    );
  }
}

class _InvalidBody extends StatelessWidget {
  const _InvalidBody({
    required this.result,
    required this.tone,
    required this.icon,
    required this.title,
    required this.message,
  });

  final Invalid result;
  final BannerTone tone;
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final masked = result.maskedId;
    final type = result.cardType;
    final expired = result.expiryDate;
    final rows = <Widget>[
      if (masked != null)
        KeyValueRow(
          label: l10n.resultNumberChecked,
          value: masked,
          semanticValue: l10n.maskedNumberSemantics(
            IdMasker.visibleTail(masked),
          ),
        ),
      if (type != null)
        KeyValueRow(
          label: l10n.resultCardType,
          valueWidget: CardTypeBadge(cardType: type),
        ),
      if (result.reason == InvalidReason.expired && expired != null)
        KeyValueRow(
          label: l10n.resultExpiredOn,
          value: ManilaTime.calendarDate(expired),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ResultBanner(tone: tone, icon: icon, title: title, message: message),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 16),
          InfoCard(
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const CardDivider(space: 8),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
