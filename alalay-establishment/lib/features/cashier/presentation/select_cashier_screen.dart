import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/pin_dialog.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/widgets/auth_hero.dart';
import '../data/cashier_list_repository.dart';
import '../data/establishment_repository.dart';
import '../domain/cashier_name.dart';
import 'edit_cashier_list_screen.dart';

/// Sign-in, step 2 of 2: "Who is on duty?". The cashier picks a name from
/// the store's list on the server; names are never typed here. Also opened
/// from Settings ("Change cashier").
class SelectCashierScreen extends ConsumerStatefulWidget {
  const SelectCashierScreen({super.key});

  @override
  ConsumerState<SelectCashierScreen> createState() =>
      _SelectCashierScreenState();
}

class _SelectCashierScreenState extends ConsumerState<SelectCashierScreen> {
  String? _selectedId;
  bool _showChooseFirst = false;
  final _chooseFirstKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _selectedId = ref.read(currentCashierProvider)?.id;
  }

  Future<void> _proceed(List<CashierName> list) async {
    final chosen = list.where((c) => c.id == _selectedId).firstOrNull;
    if (chosen == null) {
      setState(() => _showChooseFirst = true);
      scrollIntoView(_chooseFirstKey);
      return;
    }
    await ref.read(currentCashierProvider.notifier).select(chosen);
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _editList() async {
    final ok = await showPinDialog(context);
    if (!ok || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EditCashierListScreen()),
    );
  }

  Future<void> _addFirst() async {
    final l10n = context.l10n;
    // Adding a cashier is a cashier-list edit: the server needs the PIN.
    if (!await showPinDialog(context) || !mounted) return;
    final unlock = ref.read(pinUnlockProvider.notifier);
    try {
      final name = await showCashierNameDialog(
        context,
        title: l10n.dutyAddCashier,
        existing: const [],
      );
      if (name == null || !mounted) return;
      final cashier = await ref.read(cashierListProvider.notifier).add(name);
      if (mounted) setState(() => _selectedId = cashier.id);
    } on PinRequiredException {
      if (mounted) _showError(l10n.pinRequired);
    } on ApiException catch (e) {
      if (mounted) _showError(l10n.apiError(e));
    } finally {
      unlock.lock();
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final session = ref.watch(authSessionProvider);
    final cashiers = ref.watch(cashierListProvider);
    final fromSettings =
        ref.watch(currentCashierProvider) != null && context.canPop();
    final list = cashiers.value ?? const <CashierName>[];

    final content = cashiers.when(
      skipLoadingOnReload: true,
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: LoadingView(),
      ),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(cashierListProvider),
      ),
      data: (list) => list.isEmpty
          ? StateMessage(
              icon: Icons.group_add_outlined,
              title: l10n.dutyEmptyTitle,
              message: l10n.dutyEmptyBody,
              action: PrimaryButton(
                label: l10n.dutyAddCashier,
                icon: Icons.person_add_alt_1,
                onPressed: _addFirst,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_showChooseFirst && _selectedId == null) ...[
                  StatusBanner(
                    key: _chooseFirstKey,
                    tone: BannerTone.error,
                    title: l10n.dutyChooseFirst,
                    liveRegion: true,
                  ),
                  const SizedBox(height: 12),
                ],
                for (final c in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _CashierTile(
                      cashier: c,
                      selected: c.id == _selectedId,
                      onTap: () => setState(() {
                        _selectedId = c.id;
                        _showChooseFirst = false;
                      }),
                    ),
                  ),
              ],
            ),
    );

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.dutyTitle,
            style: AppTextStyles.headline.copyWith(color: palette.primary),
          ),
        ),
        if (session != null) ...[
          const SizedBox(height: 4),
          Text(
            [
              session.establishment.name,
              session.establishment.branch,
            ].where((s) => s.trim().isNotEmpty).join(' · '),
            style: AppTextStyles.bodyStrong.copyWith(color: palette.text),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          l10n.dutyIntro,
          style: AppTextStyles.body.copyWith(color: palette.textSecondary),
        ),
        const SizedBox(height: 20),
      ],
    );

    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (list.isNotEmpty) ...[
          PrimaryButton(
            label: l10n.dutyProceed,
            icon: Icons.arrow_forward,
            onPressed: () => _proceed(list),
          ),
          const SizedBox(height: 10),
          OutlinedAppButton(
            label: l10n.dutyEditList,
            icon: Icons.lock_outline,
            onPressed: _editList,
          ),
        ],
        if (!fromSettings) ...[
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () => ref.read(authSessionProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: Text(l10n.dutySignOut),
          ),
        ],
      ],
    );

    if (fromSettings) {
      // "Change cashier": a normal page with the header and a back button.
      return AppScaffold(
        onBack: () => context.pop(),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [heading, content, const SizedBox(height: 8), actions],
        ),
      );
    }

    return Scaffold(
      backgroundColor: palette.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHero(compact: true, caption: l10n.signInStep(2, 2)),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDimens.pagePadding + 4,
                0,
                AppDimens.pagePadding + 4,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  content,
                  const SizedBox(height: 8),
                  actions,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashierTile extends StatelessWidget {
  const _CashierTile({
    required this.cashier,
    required this.selected,
    required this.onTap,
  });

  final CashierName cashier;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: cashier.name,
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.tint : palette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: selected
              ? BorderSide(color: palette.primary, width: 2)
              : palette.borderSide,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  InitialsAvatar(name: cashier.name, size: 44),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      cashier.name,
                      style: AppTextStyles.subtitle.copyWith(
                        color: palette.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // A check mark, not only the color, marks the choice.
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? palette.primary : palette.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
