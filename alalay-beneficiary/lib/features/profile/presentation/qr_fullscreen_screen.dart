import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/brightness_boost.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../data/profile_repository.dart';
import 'widgets/card_qr_code.dart';
import 'widgets/digital_id_card.dart';

/// The card with a large QR at full screen brightness, for the cashier to
/// scan.
class QrFullscreenScreen extends ConsumerWidget {
  const QrFullscreenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final payload = ref.watch(cardQrProvider).value;
    final profile = ref.watch(profileProvider).value?.value;

    final Widget body;
    if (payload == null || profile == null) {
      body = LoadingView(label: l10n.cardQrLoading);
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(
          AppDimens.pagePadding,
          16,
          AppDimens.pagePadding,
          24,
        ),
        children: [
          DigitalIdCard(
            profile: profile,
            qr: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) => QrFrame(
                    child: CardQrCode(
                      payload: payload,
                      size: math.min(constraints.maxWidth - 26, 360),
                      semanticLabel: l10n.cardQrSemantics,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.qrHoldSteady,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.subtitle.copyWith(color: palette.text),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return BrightnessBoost(
      child: AppScaffold(
        scrollable: false,
        headerTrailing: IconButton(
          tooltip: l10n.close,
          iconSize: 30,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.close),
        ),
        body: body,
      ),
    );
  }
}
