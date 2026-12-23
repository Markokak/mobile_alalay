import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/text_width.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_hero.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idNumber = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  /// "Remember my ID number": the ID kept in secure storage (never the
  /// password), shown masked.
  bool _remember = false;
  String? _rememberedId;
  bool _useRemembered = false;

  @override
  void initState() {
    super.initState();
    _loadRememberedId();
  }

  Future<void> _loadRememberedId() async {
    final id = await ref.read(authRepositoryProvider).rememberedIdNumber();
    if (!mounted || id == null) return;
    setState(() {
      _rememberedId = id;
      _useRemembered = true;
      _remember = true;
    });
  }

  @override
  void dispose() {
    _idNumber.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authSessionProvider.notifier)
          .login(
            idNumber: _useRemembered ? _rememberedId! : _idNumber.text,
            password: _password.text,
            rememberId: _remember,
          );
      // The router moves to Home once the session is set.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = switch (e.code) {
          'INVALID_CREDENTIALS' => l10n.loginInvalidCredentials,
          'ACCOUNT_DISABLED' => l10n.loginAccountDisabled,
          _ => l10n.apiError(e),
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _useAnotherId() {
    setState(() {
      _useRemembered = false;
      _idNumber.clear();
    });
  }

  void _forgotPassword() {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.support_agent, size: 36),
        title: Text(l10n.forgotPasswordTitle),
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
    return Scaffold(
      backgroundColor: palette.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        StatusBanner(
                          tone: BannerTone.error,
                          title: _error!,
                          liveRegion: true,
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_useRemembered && _rememberedId != null)
                        _RememberedId(
                          maskedId: IdMasker.mask(_rememberedId),
                          onUseAnother: _busy ? null : _useAnotherId,
                        )
                      else
                        LabeledField(
                          label: l10n.loginIdLabel,
                          child: TextFormField(
                            controller: _idNumber,
                            enabled: !_busy,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.characters,
                            inputFormatters: [UpperCaseFormatter()],
                            autofillHints: const [AutofillHints.username],
                            style: AppTextStyles.body,
                            decoration: InputDecoration(
                              hintText: breakAfterHyphens(
                                AppConfig.idNumberExample,
                              ),
                              helperText: l10n.loginIdHint(
                                breakAfterHyphens(AppConfig.idNumberExample),
                              ),
                              prefixIcon: const Icon(Icons.badge_outlined),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? l10n.loginIdRequired
                                : null,
                          ),
                        ),
                      const SizedBox(height: 16),
                      LabeledField(
                        label: l10n.loginPasswordLabel,
                        child: TextFormField(
                          controller: _password,
                          enabled: !_busy,
                          obscureText: _obscure,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          style: AppTextStyles.body,
                          decoration: InputDecoration(
                            hintText: l10n.loginPasswordHint,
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
                              ? l10n.loginPasswordRequired
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 4,
                        children: [
                          _RememberCheckbox(
                            value: _remember,
                            enabled: !_busy,
                            label: l10n.loginRememberMe,
                            onChanged: (v) => setState(() => _remember = v),
                          ),
                          TextButton(
                            onPressed: _busy ? null : _forgotPassword,
                            child: Text(l10n.loginForgotPassword),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        label: l10n.loginButton,
                        icon: Icons.login,
                        loading: _busy,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: 28),
                      Text(
                        l10n.loginFirstTime,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedAppButton(
                        label: l10n.loginActivateButton,
                        icon: Icons.how_to_reg_outlined,
                        onPressed: _busy ? null : () => context.push('/claim'),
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

/// The remembered ID number, masked, with a way to type another one.
class _RememberedId extends StatelessWidget {
  const _RememberedId({required this.maskedId, required this.onUseAnother});

  final String maskedId;
  final VoidCallback? onUseAnother;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(AppDimens.radiusInput),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: l10n.loginRememberedSemantics(maskedId),
            excludeSemantics: true,
            child: Row(
              children: [
                Icon(Icons.badge_outlined, color: palette.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.loginRememberedTitle,
                        style: AppTextStyles.label.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      Text(
                        maskedId,
                        style: AppTextStyles.subtitle.copyWith(
                          color: palette.text,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onUseAnother,
            child: Text(l10n.loginUseAnotherId),
          ),
        ],
      ),
    );
  }
}

class _RememberCheckbox extends StatelessWidget {
  const _RememberCheckbox({
    required this.value,
    required this.enabled,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final bool enabled;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? () => onChanged(!value) : null,
        borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
        child: Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                value: value,
                onChanged: enabled ? (v) => onChanged(v ?? false) : null,
              ),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(color: palette.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
