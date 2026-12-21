import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/alalay_header.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/pin_dialog.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../auth/data/auth_repository.dart';
import '../data/cashier_list_repository.dart';
import '../data/establishment_repository.dart';
import '../domain/cashier_name.dart';
import 'edit_cashier_list_screen.dart';

class SelectCashierScreen extends ConsumerWidget {
  const SelectCashierScreen({super.key});

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    CashierName cashier,
  ) async {
    await ref.read(currentCashierProvider.notifier).select(cashier);
    if (context.mounted) context.go('/home');
  }

  Future<void> _editList(BuildContext context) async {
    final ok = await showPinDialog(context);
    if (!ok || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EditCashierListScreen()),
    );
  }

  Future<void> _addFirst(BuildContext context, WidgetRef ref) async {
    // Adding a cashier is a cashier-list edit: the server needs the PIN.
    if (!await showPinDialog(context) || !context.mounted) return;
    final unlock = ref.read(pinUnlockProvider.notifier);
    try {
      final name = await showCashierNameDialog(
        context,
        title: 'Add cashier',
        existing: const [],
      );
      if (name == null || !context.mounted) return;
      final cashier = await ref.read(cashierListProvider.notifier).add(name);
      if (context.mounted) await _select(context, ref, cashier);
    } on PinRequiredException catch (e) {
      if (context.mounted) _showError(context, e.userMessage);
    } on ApiException catch (e) {
      if (context.mounted) _showError(context, e.userMessage);
    } finally {
      unlock.lock();
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final cashiers = ref.watch(cashierListProvider);
    final current = ref.watch(currentCashierProvider);
    final canGoBack = current != null && context.canPop();

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AlalayHeader(showCashierChip: false),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppDimens.pagePadding),
              children: [
                if (canGoBack)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back'),
                    ),
                  ),
                Semantics(
                  header: true,
                  child: Text('Who is on duty?', style: AppTextStyles.display),
                ),
                const SizedBox(height: 4),
                Text(
                  session?.establishment.name ?? '',
                  style: AppTextStyles.subtitle.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                cashiers.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => const StatusBanner(
                    tone: BannerTone.error,
                    title: 'Could not load the cashier list.',
                  ),
                  data: (list) => list.isEmpty
                      ? _EmptyList(onAdd: () => _addFirst(context, ref))
                      : Column(
                          children: [
                            for (final c in list)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _CashierTile(
                                  cashier: c,
                                  selected: c.id == current?.id,
                                  onTap: () => _select(context, ref, c),
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                if (cashiers.value?.isNotEmpty ?? false)
                  OutlinedAppButton(
                    label: 'Edit cashier list',
                    icon: Icons.edit_outlined,
                    onPressed: () => _editList(context),
                  ),
                const SizedBox(height: 16),
                Text(
                  'ALALAY records the name you select.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.muted,
                ),
              ],
            ),
          ),
        ],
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
    return Semantics(
      button: true,
      selected: selected,
      label: 'Select ${cashier.name}',
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.surfaceTint : AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: Text(
                      cashier.name.characters.first.toUpperCase(),
                      style: AppTextStyles.bodyStrong.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(cashier.name, style: AppTextStyles.subtitle),
                  ),
                  Icon(
                    selected ? Icons.check_circle : Icons.chevron_right,
                    color: selected ? AppColors.primary : AppColors.textMuted,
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

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBanner(
          tone: BannerTone.info,
          title: 'No cashiers yet',
          message: 'Add the first cashier to start using ALALAY.',
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: 'Add first cashier',
          icon: Icons.person_add_alt_1,
          onPressed: onAdd,
        ),
      ],
    );
  }
}
