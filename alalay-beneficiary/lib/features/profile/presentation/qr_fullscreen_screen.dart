import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/brightness_boost.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/state_views.dart';
import '../data/profile_repository.dart';
import 'widgets/card_qr_code.dart';

/// Large QR on a white screen at full brightness, for the cashier to scan.
class QrFullscreenScreen extends ConsumerWidget {
  const QrFullscreenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payload = ref.watch(cardQrProvider).value;
    final profile = ref.watch(profileProvider).value?.value;

    return BrightnessBoost(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close',
                  iconSize: 32,
                  icon: const Icon(Icons.close, color: AppColors.text),
                  onPressed: () => context.pop(),
                ),
              ),
              Expanded(
                child: payload == null
                    ? const LoadingView(label: 'Loading your QR code')
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final size = math.min(
                            math.min(constraints.maxWidth - 48, 360.0),
                            constraints.maxHeight - 180,
                          );
                          return SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              children: [
                                if (profile != null) ...[
                                  Text(
                                    profile.displayName,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.title,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      CardTypeBadge(
                                        cardType: profile.cardType,
                                        long: true,
                                      ),
                                      Text(
                                        profile.idNumberMasked,
                                        style: AppTextStyles.bodyStrong,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                ],
                                CardQrCode(
                                  payload: payload,
                                  size: math.max(size, 200),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Hold your phone steady for the cashier to '
                                  'scan.',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.subtitle,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
