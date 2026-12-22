import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../data/establishments_repository.dart';
import '../domain/business_type.dart';
import '../domain/participating_establishment.dart';

/// Participating stores: active stores only, searched by name and filtered
/// by type on the server.
class StoresScreen extends ConsumerStatefulWidget {
  const StoresScreen({super.key});

  @override
  ConsumerState<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends ConsumerState<StoresScreen> {
  final _scroll = ScrollController();
  late final TextEditingController _searchText;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchText = TextEditingController(
      text: ref.read(establishmentsFilterProvider).query,
    );
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        ref.read(establishmentsProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _searchText.dispose();
    super.dispose();
  }

  void _setFilter(EstablishmentsFilter filter) =>
      ref.read(establishmentsFilterProvider.notifier).set(filter);

  void _onSearchChanged(String text) {
    setState(() {}); // Shows or hides the clear button.
    _debounce?.cancel();
    _debounce = Timer(AppConfig.searchDebounce, () {
      if (!mounted) return;
      _setFilter(ref.read(establishmentsFilterProvider).withQuery(text));
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchText.clear();
    setState(() {});
    _setFilter(ref.read(establishmentsFilterProvider).withQuery(''));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final async = ref.watch(establishmentsProvider);
    final filter = ref.watch(establishmentsFilterProvider);
    final notifier = ref.read(establishmentsProvider.notifier);
    final state = async.value;

    final header = <Widget>[
      Text(
        l10n.storesIntro,
        style: AppTextStyles.body.copyWith(color: palette.textSecondary),
      ),
      const SizedBox(height: AppDimens.sectionGap),
      InfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledField(
              label: l10n.storesSearchLabel,
              child: TextField(
                controller: _searchText,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search, color: palette.textSecondary),
                  suffixIcon: _searchText.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.clearSearch,
                          onPressed: _clearSearch,
                          icon: Icon(Icons.close, color: palette.textSecondary),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            OptionChips<BusinessType>(
              label: l10n.storesTypeLabel,
              allLabel: l10n.filterAll,
              options: [
                for (final type in BusinessType.values)
                  (type, l10n.businessType(type)),
              ],
              selected: filter.businessType,
              onSelected: (type) => _setFilter(filter.withBusinessType(type)),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppDimens.sectionGap),
    ];

    final List<ParticipatingEstablishment> items;
    final Widget? footer;
    if (state == null) {
      items = const [];
      footer = async.hasError
          ? ErrorView(
              error: async.error!,
              onRetry: () => ref.invalidate(establishmentsProvider),
            )
          : LoadingView(label: l10n.storesLoading);
    } else {
      items = state.items;
      if (state.staleError != null && state.savedAt != null) {
        header.addAll([
          StaleBanner(error: state.staleError!, savedAt: state.savedAt!),
          const SizedBox(height: AppDimens.sectionGap),
        ]);
      }
      if (async.isLoading) {
        header.addAll([
          Semantics(
            label: l10n.storesLoading,
            child: const LinearProgressIndicator(),
          ),
          const SizedBox(height: 12),
        ]);
      }
      if (items.isNotEmpty) {
        header.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                l10n.storesCount(state.total),
                style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
              ),
            ),
          ),
        );
      }
      if (items.isEmpty && !async.isLoading) {
        footer = EmptyView(
          icon: Icons.storefront_outlined,
          title: l10n.storesEmptyTitle,
          message: l10n.storesEmptyBody,
        );
      } else if (state.loadMoreError != null) {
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
    }

    return AppScaffold(
      title: l10n.storesTitle,
      onBack: () => context.pop(),
      scrollable: false,
      body: RefreshIndicator(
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
              sliver: SliverList.list(children: header),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.pagePadding,
              ),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _StoreCard(store: items[i]),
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
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store});

  final ParticipatingEstablishment store;

  static IconData iconFor(BusinessType type) => switch (type) {
    BusinessType.pharmacy => Icons.local_pharmacy_outlined,
    BusinessType.grocery => Icons.local_grocery_store_outlined,
    BusinessType.restaurant => Icons.restaurant_outlined,
    BusinessType.other => Icons.storefront_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final type = l10n.businessType(store.businessType);
    return MergeSemantics(
      child: InfoCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: palette.tint,
                borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
              ),
              child: Icon(iconFor(store.businessType), color: palette.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.name,
                    style: AppTextStyles.subtitle.copyWith(color: palette.text),
                  ),
                  if (store.branch.isNotEmpty)
                    Text(
                      store.branch,
                      style: AppTextStyles.body.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  const SizedBox(height: 8),
                  AppBadge(label: type, tone: BannerTone.info),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
