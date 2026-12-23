import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_hero.dart';

/// Sign-in, step 1 of 2: the establishment account. In step 2 the cashier on
/// duty types his or her name (CashierNameScreen); the router moves on once
/// the session is set.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _errorKey = GlobalKey();
  final _usernameKey = GlobalKey();
  final _passwordKey = GlobalKey();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      scrollIntoView(
        _username.text.trim().isEmpty ? _usernameKey : _passwordKey,
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authSessionProvider.notifier)
          .login(
            username: _username.text,
            password: _password.text,
            rememberMe: _remember,
          );
      // The router moves to step 2 once the session is set.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = switch (e) {
          ApiException(code: 'ACCOUNT_SUSPENDED') => l10n.signInSuspended,
          ApiException(type: ApiErrorType.unauthorized) => l10n.signInWrong,
          _ => l10n.apiError(e),
        },
      );
      scrollIntoView(_errorKey);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _forgotPassword() {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.forgotPassword),
        content: Text(l10n.forgotPasswordBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final demoMode = ref.watch(demoModeProvider);
    return Scaffold(
      backgroundColor: palette.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHero(caption: l10n.signInStep(1, 2)),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppDimens.pagePadding + 4,
                4,
                AppDimens.pagePadding + 4,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.signInTitle,
                          style: AppTextStyles.headline.copyWith(
                            color: palette.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.signInIntro,
                        style: AppTextStyles.body.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      if (demoMode) ...[
                        const SizedBox(height: 16),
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
                      ],
                      const SizedBox(height: 20),
                      if (_error != null) ...[
                        StatusBanner(
                          key: _errorKey,
                          tone: BannerTone.error,
                          title: l10n.signInFailedTitle,
                          message: _error,
                          liveRegion: true,
                        ),
                        const SizedBox(height: 16),
                      ],
                      LabeledField(
                        key: _usernameKey,
                        label: l10n.usernameLabel,
                        child: TextFormField(
                          controller: _username,
                          enabled: !_busy,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                          decoration: InputDecoration(
                            hintText: l10n.usernameHint,
                            prefixIcon: const Icon(Icons.storefront_outlined),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? l10n.usernameRequired
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      LabeledField(
                        key: _passwordKey,
                        label: l10n.passwordLabel,
                        child: TextFormField(
                          controller: _password,
                          enabled: !_busy,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: l10n.passwordHint,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscure
                                  ? l10n.showPassword
                                  : l10n.hidePassword,
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) => (v == null || v.isEmpty)
                              ? l10n.passwordRequired
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      MergeSemantics(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: _busy
                              ? null
                              : () => setState(() => _remember = !_remember),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: _remember,
                                  onChanged: _busy
                                      ? null
                                      : (v) => setState(
                                          () => _remember = v ?? false,
                                        ),
                                ),
                                Expanded(
                                  child: Text(
                                    l10n.rememberMe,
                                    style: AppTextStyles.body,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _forgotPassword,
                          child: Text(l10n.forgotPassword),
                        ),
                      ),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: l10n.signInButton,
                        icon: Icons.login,
                        loading: _busy,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
