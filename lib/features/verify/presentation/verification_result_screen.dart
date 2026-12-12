import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../domain/verification_result.dart';
import 'verification_flow.dart';

class VerificationResultScreen extends ConsumerWidget {
  const VerificationResultScreen({super.key});

  void _restart(BuildContext context, WidgetRef ref, VerifyMode mode) {
    ref.read(verificationFlowProvider.notifier).reset(mode: mode);
    context.go('/verify');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(verificationFlowProvider.select((s) => s.result));
    if (result == null) return const SizedBox.shrink();

    final secondary = Row(
      children: [
        Expanded(
          child: OutlinedAppButton(
            label: 'Scan again',
            icon: Icons.qr_code_scanner,
            onPressed: () => _restart(context, ref, VerifyMode.scan),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedAppButton(
            label: 'Enter ID',
            icon: Icons.keyboard_outlined,
            onPressed: () => _restart(context, ref, VerifyMode.manual),
          ),
        ),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _restart(context, ref, VerifyMode.scan);
      },
      child: AppScaffold(
        title: 'Card check',
        onBack: () => _restart(context, ref, VerifyMode.scan),
        body: switch (result) {
          Valid(:final cardholder) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StatusBanner(
                tone: BannerTone.success,
                title: 'Valid card',
                message: 'You can continue to the transaction.',
              ),
              const SizedBox(height: 16),
              InfoCard(
                heading: 'Cardholder',
                child: Column(
                  children: [
                    if (AppConfig.showCardholderName &&
                        cardholder.displayName != null)
                      KeyValueRow(
                        label: 'Cardholder',
                        value: cardholder.displayName!,
                      ),
                    KeyValueRow(
                      label: 'Card type',
                      valueWidget: CardTypeBadge(cardType: cardholder.cardType),
                    ),
                    KeyValueRow(
                      label: 'ID number',
                      value: IdMasker.mask(cardholder.idNumber),
                    ),
                    KeyValueRow(
                      label: 'Barangay',
                      value: cardholder.barangay.isEmpty
                          ? '—'
                          : cardholder.barangay,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Invalid(:final reason, :final maskedId) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StatusBanner(
                tone: BannerTone.error,
                title: reason == InvalidReason.networkError
                    ? 'Connection problem'
                    : 'Invalid card',
                message: reason.message,
                icon: reason == InvalidReason.networkError
                    ? Icons.wifi_off
                    : null,
              ),
              const SizedBox(height: 16),
              InfoCard(
                child: KeyValueRow(label: 'Number checked', value: maskedId),
              ),
            ],
          ),
        },
        bottom: switch (result) {
          Valid() => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: 'Continue to receipt',
                icon: Icons.receipt_long,
                onPressed: () => context.push('/verify/receipt'),
              ),
              const SizedBox(height: 10),
              secondary,
            ],
          ),
          Invalid() => secondary,
        },
      ),
    );
  }
}
