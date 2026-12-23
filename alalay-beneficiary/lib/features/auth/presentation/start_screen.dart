import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../../l10n/l10n.dart';
import '../data/auth_repository.dart';
import '../domain/beneficiary_session.dart';
import 'widgets/auth_hero.dart';

/// First page on a phone that is not signed in. When this phone was signed
/// out, it says why.
class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({super.key});

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _demoLogin() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(authSessionProvider.notifier)
          .demoLogin(username: _username.text, password: _password.text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final demoMode = ref.watch(demoModeProvider);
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
                  if (demoMode) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        l10n.demoModeNotice,
                        style: AppTextStyles.label.copyWith(
                          color: palette.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Semantics(
                    header: true,
                    child: WholeWordText(
                      demoMode ? l10n.demoLoginTitle : l10n.startTitle,
                      style: AppTextStyles.headline.copyWith(
                        color: palette.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    demoMode ? l10n.demoLoginBody : l10n.startBody,
                    style: AppTextStyles.body.copyWith(color: palette.text),
                  ),
                  if (demoMode) ...[
                    const SizedBox(height: 20),
                    AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LabeledField(
                              label: l10n.usernameLabel,
                              child: TextFormField(
                                controller: _username,
                                enabled: !_busy,
                                autocorrect: false,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: l10n.usernameHint,
                                  prefixIcon: const Icon(Icons.person_outline),
                                ),
                                validator: (value) =>
                                    value == null || value.trim().isEmpty
                                    ? l10n.usernameRequired
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 16),
                            LabeledField(
                              label: l10n.passwordLabel,
                              child: TextFormField(
                                controller: _password,
                                enabled: !_busy,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _demoLogin(),
                                decoration: InputDecoration(
                                  hintText: l10n.passwordHint,
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    tooltip: _obscurePassword
                                        ? l10n.showPassword
                                        : l10n.hidePassword,
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                    ),
                                    onPressed: () => setState(
                                      () =>
                                          _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ),
                                validator: (value) =>
                                    value == null || value.isEmpty
                                    ? l10n.passwordRequired
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 20),
                            PrimaryButton(
                              label: l10n.demoLoginButton,
                              icon: Icons.login,
                              loading: _busy,
                              onPressed: _demoLogin,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.demoActivationNote,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: demoMode
                        ? l10n.activateButton
                        : l10n.startScanButton,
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
