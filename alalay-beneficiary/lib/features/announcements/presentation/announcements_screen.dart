import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/l10n.dart';
import '../data/announcements_repository.dart';
import 'widgets/announcement_tile.dart';

/// All announcements for the holder's card type and barangay, newest first.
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
    final l10n = context.l10n;
    final async = ref.watch(announcementsProvider);
    final state = async.value;
    final notifier = ref.read(announcementsProvider.notifier);

    final Widget body;
    if (state == null) {
      body = async.hasError
          ? ErrorView(
              error: async.error!,
              onRetry: () => ref.invalidate(announcementsProvider),
            )
          : LoadingView(label: l10n.announcementsLoading);
    } else {
      final Widget? footer;
      if (state.loadMoreError != null) {
        footer = SectionError(
          message: l10n.apiError(state.loadMoreError!),
          onRetry: notifier.loadMore,
        );
      } else if (state.loadingMore) {
        footer = LoadingView(label: l10n.loadingMore);
      } else if (state.hasMore) {
        footer = OutlinedAppButton(
          label: l10n.loadMore,
          icon: Icons.expand_more,
          onPressed: notifier.loadMore,
        );
      } else {
        footer = null;
      }

      body = RefreshIndicator(
        onRefresh: notifier.refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                16,
                AppDimens.pagePadding,
                0,
              ),
              sliver: SliverList.list(
                children: [
                  if (state.staleError != null && state.savedAt != null) ...[
                    StaleBanner(
                      error: state.staleError!,
                      savedAt: state.savedAt!,
                    ),
                    const SizedBox(height: AppDimens.sectionGap),
                  ],
                  if (state.items.isEmpty)
                    EmptyView(
                      icon: Icons.campaign_outlined,
                      title: l10n.announcementsEmptyTitle,
                      message: l10n.announcementsEmptyBody,
                    ),
                ],
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.pagePadding,
              ),
              sliver: SliverList.separated(
                itemCount: state.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => AnnouncementTile(
                  announcement: state.items[i],
                  onTap: () => context.push(
                    '/home/announcements/details',
                    extra: state.items[i],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding,
                12,
                AppDimens.pagePadding,
                24,
              ),
              sliver: SliverToBoxAdapter(child: footer),
            ),
          ],
        ),
      );
    }

    return AppScaffold(
      title: l10n.announcementsTitle,
      onBack: () => context.pop(),
      scrollable: false,
      body: body,
    );
  }
}
