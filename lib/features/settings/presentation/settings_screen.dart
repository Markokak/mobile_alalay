import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/pin_dialog.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/cashier_list_repository.dart';
import '../../verify/presentation/verification_flow.dart';
import 'logout_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    if (!await showLogoutDialog(context)) return;
    ref.read(verificationFlowProvider.notifier).reset(mode: VerifyMode.scan);
    await ref.read(authSessionProvider.notifier).logout();
    // The router redirects to /login once the session is cleared.
  }

  Future<void> _editCashiers(BuildContext context) async {
    if (await showPinDialog(context) && context.mounted) {
      await context.push('/settings/cashiers');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final cashier = ref.watch(currentCashierProvider);
    final est = session?.establishment;
    String orNotSet(String? v) => (v == null || v.isEmpty) ? 'Not set' : v;

    return AppScaffold(
      title: 'Settings',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoCard(
            heading: 'Establishment',
            child: Column(
              children: [
                KeyValueRow(label: 'Name', value: orNotSet(est?.name)),
                KeyValueRow(label: 'Branch', value: orNotSet(est?.branch)),
                KeyValueRow(
                  label: 'Business type',
                  value: est?.businessType.label ?? 'Not set',
                ),
                KeyValueRow(
                  label: 'Branch code',
                  value: orNotSet(est?.branchCode),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          InfoCard(
            heading: 'Cashier on duty',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(cashier?.name ?? '—', style: AppTextStyles.subtitle),
                const SizedBox(height: 12),
                OutlinedAppButton(
                  label: 'Switch cashier',
                  icon: Icons.swap_horiz,
                  onPressed: () => context.push('/select-cashier'),
                ),
                const SizedBox(height: 10),
                OutlinedAppButton(
                  label: 'Edit cashier list',
                  icon: Icons.edit_outlined,
                  onPressed: () => _editCashiers(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          InfoCard(
            heading: 'Privacy',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Card ID numbers are always shown masked: only the last '
                  '${AppConfig.maskVisibleDigits} digits are visible. The full '
                  'number is used only while a card is checked and the '
                  'transaction is saved, and is not stored on this phone.',
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 10),
                Text(
                  AppConfig.storeReceiptImage
                      ? 'Receipt photos are kept with the transaction record '
                            'so it can be reviewed.'
                      : 'Receipt photos are deleted right after the values '
                            'are read. Only the values are saved.',
                  style: AppTextStyles.body,
                ),
                const SizedBox(height: 10),
                Text(
                  'Receipt text is read on this phone. Invalid card checks '
                  'are not saved.',
                  style: AppTextStyles.body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Log out',
            icon: Icons.logout,
            color: AppColors.errorForeground,
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
    );
  }
}
