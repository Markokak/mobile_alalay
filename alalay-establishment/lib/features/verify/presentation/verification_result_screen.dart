import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_router.dart';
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
import '../../receipt/domain/discount_rules.dart';
import '../data/card_registry_repository.dart';
import '../domain/cardholder.dart';
import '../domain/verification_result.dart';
import 'verification_flow.dart';

/// Result of a card check (designs 06 valid, 07 expired, 08 not found; and
/// inactive, unreadable and no connection in the same style). Only a valid
/// card can continue. Card numbers are always masked here.
class VerificationResultScreen extends ConsumerStatefulWidget {
  const VerificationResultScreen({super.key});

  @override
  ConsumerState<VerificationResultScreen> createState() =>
      _VerificationResultScreenState();
}

class _VerificationResultScreenState
    extends ConsumerState<VerificationResultScreen> {
  bool _retrying = false;

  void _restart(VerifyMode mode) {
    ref.read(verificationFlowProvider.notifier).reset(mode: mode);
    context.go(VerifyRoutes.root);
  }

  void _continue() {
    ref.read(verificationFlowProvider.notifier).startReceipt();
    unawaited(context.push(VerifyRoutes.capture));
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
      Valid(:final cardholder) => (
        _ValidBody(cardholder: cardholder),
        PrimaryButton(
          label: l10n.resultContinue,
          icon: Icons.arrow_forward,
          onPressed: _continue,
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
  const _ValidBody({required this.cardholder});

  final Cardholder cardholder;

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
          message: l10n.resultValidBody,
        ),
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
