import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../../l10n/l10n.dart';
import '../data/auth_repository.dart';
import '../domain/beneficiary_session.dart';
import 'widgets/auth_hero.dart';

/// First page on a phone that is not signed in. When this phone was signed
/// out, it says why.
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final reason = ref.watch(authRepositoryProvider).signedOutReason;
    return Scaffold(
      backgroundColor: palette.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHero(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding + 4,
                8,
                AppDimens.pagePadding + 4,
                32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (reason != null) ...[
                    _SignedOutBanner(reason),
                    const SizedBox(height: 20),
                  ],
                  Semantics(
                    header: true,
                    child: WholeWordText(
                      l10n.startTitle,
                      style: AppTextStyles.headline.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.startBody,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: l10n.startScanButton,
                    icon: Icons.qr_code_scanner,
                    onPressed: () => context.push('/activate'),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.startNoCard,
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedOutBanner extends StatelessWidget {
  const _SignedOutBanner(this.reason);

  final SignedOutReason reason;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, message) = switch (reason) {
      SignedOutReason.otherPhone => (
        l10n.signedOutOtherPhoneTitle,
        l10n.signedOutOtherPhoneBody,
      ),
      SignedOutReason.deactivated => (
        l10n.accountDeactivatedTitle,
        l10n.accountDeactivatedBody,
      ),
      SignedOutReason.ended => (
        l10n.signedOutEndedTitle,
        l10n.signedOutEndedBody,
      ),
    };
    return StatusBanner(
      tone: BannerTone.warning,
      title: title,
      message: message,
      liveRegion: true,
    );
  }
}
