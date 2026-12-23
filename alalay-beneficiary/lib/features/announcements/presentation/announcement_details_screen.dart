import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../../l10n/l10n.dart';
import '../domain/announcement.dart';

/// One announcement in full. Opened from Home or the list, which pass it in
/// (the API has no single-announcement endpoint).
class AnnouncementDetailsScreen extends StatelessWidget {
  const AnnouncementDetailsScreen({super.key, required this.announcement});

  final Announcement? announcement;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final a = announcement;
    if (a == null) {
      return AppScaffold(
        title: l10n.announcementTitle,
        onBack: () => context.pop(),
        body: EmptyView(
          icon: Icons.campaign_outlined,
          title: l10n.announcementMissing,
        ),
      );
    }

    final meta = [
      ?l10n.announcementSource(a.source),
      ManilaTime.dateTime(a.createdAt),
    ].join(' · ');

    return AppScaffold(
      title: l10n.announcementTitle,
      onBack: () => context.pop(),
      body: InfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.tint,
                    borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
                  ),
                  child: Icon(Icons.campaign_outlined, color: palette.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      meta,
                      style: AppTextStyles.label.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: WholeWordText(
                a.title,
                style: AppTextStyles.title.copyWith(color: palette.text),
              ),
            ),
            if (a.barangay != null && a.barangay!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                l10n.announcementForBarangay(a.barangay!),
                style: AppTextStyles.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
            const CardDivider(space: 24),
            // Can be selected, to copy a place or a number.
            SelectionArea(
              child: WholeWordText(
                a.body,
                style: AppTextStyles.bodyLarge.copyWith(color: palette.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
