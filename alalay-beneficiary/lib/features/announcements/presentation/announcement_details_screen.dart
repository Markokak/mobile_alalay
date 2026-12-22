import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/announcement.dart';

class AnnouncementDetailsScreen extends StatelessWidget {
  const AnnouncementDetailsScreen({super.key, required this.announcement});

  final Announcement? announcement;

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    return AppScaffold(
      title: 'Announcement',
      onBack: () => context.pop(),
      body: a == null
          ? const EmptyView(
              icon: Icons.campaign_outlined,
              title: 'Open this announcement from the list',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    ?a.sourceLabel,
                    ManilaTime.dateTime(a.createdAt),
                  ].join(' · '),
                  style: AppTextStyles.label,
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: true,
                  child: Text(a.title, style: AppTextStyles.title),
                ),
                if (a.barangay != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'For Barangay ${a.barangay}',
                    style: AppTextStyles.muted,
                  ),
                ],
                const SizedBox(height: 16),
                SelectableText(
                  a.body,
                  style: AppTextStyles.body.copyWith(fontSize: 16),
                ),
              ],
            ),
    );
  }
}
