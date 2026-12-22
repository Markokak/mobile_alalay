import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../data/announcements_repository.dart';
import '../domain/announcement.dart';

class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() =>
      _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        ref.read(announcementsProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(announcementsProvider);
    final state = async.value;

    final Widget body;
    if (state == null) {
      body = async.hasError
          ? ErrorView(
              error: async.error!,
              onRetry: () => ref.invalidate(announcementsProvider),
            )
          : const LoadingView(label: 'Loading announcements');
    } else {
      final notifier = ref.read(announcementsProvider.notifier);
      body = RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            8,
            AppDimens.pagePadding,
            24,
          ),
          children: [
            if (state.staleError != null && state.savedAt != null) ...[
              StaleBanner(error: state.staleError!, savedAt: state.savedAt!),
              const SizedBox(height: 12),
            ],
            if (state.items.isEmpty)
              const EmptyView(
                icon: Icons.campaign_outlined,
                title: 'No announcements',
                message:
                    'News from the city, OSCA and PDAO for your card '
                    'and barangay will appear here.',
              ),
            for (final a in state.items) _AnnouncementTile(announcement: a),
            if (state.loadingMore)
              const LoadingView(label: 'Loading more')
            else if (state.loadMoreError != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: OutlinedAppButton(
                  label: 'Load more',
                  icon: Icons.refresh,
                  onPressed: notifier.loadMore,
                ),
              ),
          ],
        ),
      );
    }

    return AppScaffold(title: 'Announcements', scrollable: false, body: body);
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({required this.announcement});

  final Announcement announcement;

  @override
  Widget build(BuildContext context) {
    final a = announcement;
    final meta = [?a.sourceLabel, ManilaTime.date(a.createdAt)].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          onTap: () => context.push('/news/details', extra: a),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meta, style: AppTextStyles.label),
                const SizedBox(height: 4),
                Text(a.title, style: AppTextStyles.subtitle),
                const SizedBox(height: 4),
                Text(
                  a.body,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
