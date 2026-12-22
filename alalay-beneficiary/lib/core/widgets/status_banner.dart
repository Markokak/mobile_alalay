import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';

enum BannerTone { success, warning, error, info }

/// Colors of a tone in the current palette.
class ToneColors {
  const ToneColors(this.foreground, this.background);

  final Color foreground;
  final Color background;

  static ToneColors of(BuildContext context, BannerTone tone) {
    final p = context.palette;
    return switch (tone) {
      BannerTone.success => ToneColors(p.success, p.successBackground),
      BannerTone.warning => ToneColors(p.warning, p.warningBackground),
      BannerTone.error => ToneColors(p.error, p.errorBackground),
      BannerTone.info => ToneColors(p.primary, p.tint),
    };
  }
}

/// Notice box: tone color, an icon, a title and an optional message. The
/// icon is always drawn, so the notice never relies on color alone.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.tone,
    required this.title,
    this.message,
    this.icon,
    this.action,
    this.liveRegion = false,
  });

  final BannerTone tone;
  final String title;
  final String? message;

  /// Defaults to the tone's icon.
  final IconData? icon;

  /// Shown under the message (a text button, for example).
  final Widget? action;

  /// Announce the notice when it appears (form errors).
  final bool liveRegion;

  static IconData defaultIcon(BannerTone tone) => switch (tone) {
    BannerTone.success => Icons.check_circle,
    BannerTone.warning => Icons.warning_amber_rounded,
    BannerTone.error => Icons.error,
    BannerTone.info => Icons.info,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colors = ToneColors.of(context, tone);
    return Semantics(
      liveRegion: liveRegion,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          border: Border.all(
            color: colors.foreground,
            width: palette.isHighContrast ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? defaultIcon(tone), color: colors.foreground, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.subtitle.copyWith(
                      color: colors.foreground,
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      message!,
                      style: AppTextStyles.body.copyWith(
                        color: palette.isHighContrast
                            ? palette.text
                            : colors.foreground,
                      ),
                    ),
                  ],
                  if (action != null) ...[const SizedBox(height: 4), action!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
