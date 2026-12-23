import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/utils/text_width.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_hero.dart';

/// First-time activation (`POST /auth/claim`): the cardholder proves the card
/// is theirs with the ID number and birthdate on the card, sets a password
/// and accepts the privacy notice.
class ClaimScreen extends ConsumerStatefulWidget {
  const ClaimScreen({super.key});

  @override
  ConsumerState<ClaimScreen> createState() => _ClaimScreenState();
}

class _ClaimScreenState extends ConsumerState<ClaimScreen> {
  final _formKey = GlobalKey<FormState>();
  final _idNumber = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  DateTime? _birthdate;
  bool _consent = false;
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  bool _alreadyClaimed = false;
  bool _birthdateMissing = false;
  bool _consentMissing = false;

  @override
  void dispose() {
    _idNumber.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _pickBirthdate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthdate ?? DateTime(now.year - 60, 1, 1),
      firstDate: DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: context.l10n.claimBirthdatePickerHelp,
    );
    if (picked != null) {
      setState(() {
        _birthdate = picked;
        _birthdateMissing = false;
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    final formOk = _formKey.currentState!.validate();
    setState(() {
      _birthdateMissing = _birthdate == null;
      _consentMissing = !_consent;
    });
    if (!formOk || _birthdate == null || !_consent) return;

    setState(() {
      _busy = true;
      _error = null;
      _alreadyClaimed = false;
    });
    try {
      await ref
          .read(authSessionProvider.notifier)
          .claim(
            idNumber: _idNumber.text,
            birthdate: _birthdate!,
            password: _password.text,
            consent: _consent,
          );
      // The router moves to Home once the session is set.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _alreadyClaimed = e.code == 'ALREADY_CLAIMED';
        _error = switch (e.code) {
          'CLAIM_MISMATCH' => l10n.claimMismatch,
          'ALREADY_CLAIMED' => l10n.claimAlreadyClaimed,
          _ => l10n.apiError(e),
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final passwordToggle = IconButton(
      tooltip: _obscure ? l10n.showPassword : l10n.hidePassword,
      icon: Icon(
        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      ),
      onPressed: () => setState(() => _obscure = !_obscure),
    );

    return Scaffold(
      backgroundColor: palette.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHero(compact: true, onBack: _busy ? null : () => context.pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding + 4,
                0,
                AppDimens.pagePadding + 4,
                32,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.claimTitle,
                        style: AppTextStyles.headline.copyWith(
                          color: palette.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.claimIntro,
                      style: AppTextStyles.body.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      StatusBanner(
                        tone: BannerTone.error,
                        title: _error!,
                        liveRegion: true,
                        action: _alreadyClaimed
                            ? TextButton(
                                onPressed: () => context.go('/login'),
                                child: Text(l10n.claimGoToLogin),
                              )
                            : null,
                      ),
                      const SizedBox(height: 16),
                    ],
                    LabeledField(
                      label: l10n.loginIdLabel,
                      child: TextFormField(
                        controller: _idNumber,
                        enabled: !_busy,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [UpperCaseFormatter()],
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
                        validator: (v) {
                          final id = AuthRepository.normalizeIdNumber(v ?? '');
                          if (id.isEmpty) return l10n.loginIdRequired;
                          if (!AppConfig.idNumberRegExp.hasMatch(id)) {
                            return l10n.claimIdFormatError(
                              breakAfterHyphens(AppConfig.idNumberExample),
                            );
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    PickerField(
                      label: l10n.claimBirthdateLabel,
                      placeholder: l10n.claimBirthdateChoose,
                      value: _birthdate == null
                          ? null
                          : ManilaTime.calendarDate(_birthdate!),
                      icon: Icons.cake_outlined,
                      onTap: _busy ? () {} : _pickBirthdate,
                    ),
                    if (_birthdateMissing)
                      _FieldError(l10n.claimBirthdateRequired),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: l10n.claimNewPasswordLabel,
                      child: TextFormField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        style: AppTextStyles.body,
                        decoration: InputDecoration(
                          helperText: l10n.claimPasswordHelper(
                            AppConfig.passwordMinLength,
                          ),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: passwordToggle,
                        ),
                        validator: (v) =>
                            (v ?? '').length < AppConfig.passwordMinLength
                            ? l10n.claimPasswordTooShort(
                                AppConfig.passwordMinLength,
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: l10n.claimConfirmPasswordLabel,
                      child: TextFormField(
                        controller: _confirm,
                        enabled: !_busy,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.done,
                        style: AppTextStyles.body,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (v) => v != _password.text
                            ? l10n.claimPasswordMismatch
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ConsentRow(
                      value: _consent,
                      enabled: !_busy,
                      missing: _consentMissing,
                      onChanged: (v) => setState(() {
                        _consent = v;
                        if (v) _consentMissing = false;
                      }),
                      onOpenNotice: () => context.push('/privacy'),
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: l10n.claimButton,
                      loading: _busy,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldError extends StatelessWidget {
  const _FieldError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, top: 6),
      child: Semantics(
        liveRegion: true,
        child: Text(
          text,
          style: AppTextStyles.caption.copyWith(color: context.palette.error),
        ),
      ),
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.value,
    required this.enabled,
    required this.missing,
    required this.onChanged,
    required this.onOpenNotice,
  });

  final bool value;
  final bool enabled;
  final bool missing;
  final ValueChanged<bool> onChanged;
  final VoidCallback onOpenNotice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MergeSemantics(
          child: InkWell(
            onTap: enabled ? () => onChanged(!value) : null,
            borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: value,
                  onChanged: enabled ? (v) => onChanged(v ?? false) : null,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 8),
                    child: Text(
                      l10n.claimConsentText,
                      style: AppTextStyles.body.copyWith(color: palette.text),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        TextButton.icon(
          onPressed: onOpenNotice,
          icon: const Icon(Icons.privacy_tip_outlined),
          label: Text(l10n.claimReadNotice),
        ),
        if (missing) _FieldError(l10n.claimConsentRequired),
      ],
    );
  }
}
