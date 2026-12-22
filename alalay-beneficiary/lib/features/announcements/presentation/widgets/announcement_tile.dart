import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/manila_time.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/announcement.dart';

/// One announcement: source and date, title and the start of the text.
/// [compact] (Home) leaves out the text.
class AnnouncementTile extends StatelessWidget {
  const AnnouncementTile({
    super.key,
    required this.announcement,
    required this.onTap,
    this.compact = false,
  });

  final Announcement announcement;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final a = announcement;
    final meta = [
      ?context.l10n.announcementSource(a.source),
      ManilaTime.date(a.createdAt),
    ].join(' · ');

    return Material(
      color: compact ? palette.tint : palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        side: palette.borderSide,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: compact ? palette.card : palette.tint,
                  borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
                ),
                child: Icon(Icons.campaign_outlined, color: palette.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meta,
                      style: AppTextStyles.label.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.title,
                      style: AppTextStyles.bodyStrong.copyWith(
                        fontSize: 18,
                        color: palette.text,
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 4),
                      Text(
                        a.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.body.copyWith(color: palette.text),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: palette.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
