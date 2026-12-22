import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../auth/data/auth_repository.dart';
import '../../profile/data/profile_repository.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your card, QR code and history will be removed from this phone. '
          'Sign in again to see them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.errorForeground,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authSessionProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final profile = ref.watch(profileProvider).value?.value;

    return AppScaffold(
      title: 'Account',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (session?.provisional ?? false) ...[
            const StatusBanner(
              tone: BannerTone.warning,
              title: 'Development sign-in',
              message:
                  'The server is using its temporary login, so your '
                  'password was not checked.',
            ),
            const SizedBox(height: 12),
          ],
          if (profile != null)
            InfoCard(
              heading: 'My card',
              child: Column(
                children: [
                  KeyValueRow(label: 'Name', value: profile.displayName),
                  KeyValueRow(
                    label: 'ID number',
                    value: profile.idNumberMasked,
                  ),
                  KeyValueRow(
                    label: 'Card type',
                    valueWidget: CardTypeBadge(
                      cardType: profile.cardType,
                      long: true,
                    ),
                  ),
                  KeyValueRow(label: 'Barangay', value: profile.barangay),
                  KeyValueRow(label: 'Status', value: profile.status.label),
                  if (profile.claimedAt != null)
                    KeyValueRow(
                      label: 'Activated',
                      value: ManilaTime.date(profile.claimedAt!),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          InfoCard(
            heading: 'Need a correction?',
            child: Text(
              'Your card details come from the ALALAY registry. To correct '
              'them, contact OSCA (senior citizens) or PDAO (persons with '
              'disability).',
              style: AppTextStyles.body,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedAppButton(
            label: 'Privacy notice',
            icon: Icons.privacy_tip_outlined,
            onPressed: () => context.push('/privacy'),
          ),
          const SizedBox(height: 12),
          OutlinedAppButton(
            label: 'Sign out',
            icon: Icons.logout,
            color: AppColors.errorForeground,
            onPressed: () => _logout(context, ref),
          ),
        ],
      ),
    );
  }
}
