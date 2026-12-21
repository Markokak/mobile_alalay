import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum BannerTone { success, error, warning, info }

/// Coloured banner with an icon, a title and an optional message.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.tone,
    required this.title,
    this.message,
    this.icon,
  });

  final BannerTone tone;
  final String title;
  final String? message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, defaultIcon) = switch (tone) {
      BannerTone.success => (
        AppColors.successBackground,
        AppColors.successForeground,
        Icons.check_circle,
      ),
      BannerTone.error => (
        AppColors.errorBackground,
        AppColors.errorForeground,
        Icons.cancel,
      ),
      BannerTone.warning => (
        AppColors.warningBackground,
        AppColors.warningForeground,
        Icons.warning_amber_rounded,
      ),
      BannerTone.info => (
        AppColors.surfaceTint,
        AppColors.primary,
        Icons.info_outline,
      ),
    };

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          border: Border.all(color: fg),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? defaultIcon, color: fg, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.subtitle.copyWith(color: fg),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      message!,
                      style: AppTextStyles.body.copyWith(color: fg),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
