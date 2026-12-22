import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/manila_time.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_hero.dart';

/// First-time activation (`POST /auth/claim`): the cardholder proves the card
/// is theirs with the ID number and birthdate on the card, and sets a
/// password.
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
  String? _birthdateError;
  String? _consentError;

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
      helpText: 'Birthdate on your card',
    );
    if (picked != null) {
      setState(() {
        _birthdate = picked;
        _birthdateError = null;
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formOk = _formKey.currentState!.validate();
    setState(() {
      _birthdateError = _birthdate == null ? 'Choose your birthdate.' : null;
      _consentError = _consent
          ? null
          : 'Read and accept the privacy notice to continue.';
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
          'CLAIM_MISMATCH' =>
            'We could not match these details with an active card. Check '
                'the ID number and birthdate printed on your card.',
          'ALREADY_CLAIMED' =>
            'This card already has an account. Sign in with your password.',
          _ => e.userMessage,
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHero(
              subtitle: 'Activate your card',
              onBack: _busy ? null : () => context.pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimens.pagePadding + 12,
                8,
                AppDimens.pagePadding + 12,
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
                        'Activate your card',
                        style: AppTextStyles.title,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Use the ID number and birthdate printed on your senior '
                      'citizen or PWD card, then choose a password.',
                      style: AppTextStyles.muted,
                    ),
                    const SizedBox(height: 20),
                    if (_error != null) ...[
                      StatusBanner(tone: BannerTone.error, title: _error!),
                      if (_alreadyClaimed)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => context.go('/login'),
                            child: const Text('Go to sign in'),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _idNumber,
                      enabled: !_busy,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [UpperCaseFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'ID number',
                        helperText: AppConfig.idNumberHint,
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) {
                        final id = AuthRepository.normalizeIdNumber(v ?? '');
                        if (id.isEmpty) return 'Enter your ID number.';
                        if (!AppConfig.idNumberRegExp.hasMatch(id)) {
                          return 'Check the format: ${AppConfig.idNumberHint}.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    _BirthdateField(
                      value: _birthdate,
                      error: _birthdateError,
                      enabled: !_busy,
                      onTap: _pickBirthdate,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: 'New password',
                        helperText:
                            'At least ${AppConfig.passwordMinLength} characters',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscure ? 'Show password' : 'Hide password',
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: (v) =>
                          (v ?? '').length < AppConfig.passwordMinLength
                          ? 'Use at least ${AppConfig.passwordMinLength} characters.'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirm,
                      enabled: !_busy,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Confirm password',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (v) => v != _password.text
                          ? 'The passwords do not match.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _ConsentRow(
                      value: _consent,
                      enabled: !_busy,
                      error: _consentError,
                      onChanged: (v) => setState(() {
                        _consent = v;
                        if (v) _consentError = null;
                      }),
                      onOpenNotice: () => context.push('/privacy'),
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: 'Activate and sign in',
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

class _BirthdateField extends StatelessWidget {
  const _BirthdateField({
    required this.value,
    required this.error,
    required this.enabled,
    required this.onTap,
  });

  final DateTime? value;
  final String? error;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: value == null
          ? 'Birthdate, not chosen'
          : 'Birthdate, ${ManilaTime.calendarDate(value!)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppDimens.radiusInput),
        child: InputDecorator(
          isEmpty: value == null,
          decoration: InputDecoration(
            labelText: 'Birthdate',
            errorText: error,
            enabled: enabled,
            prefixIcon: const Icon(Icons.cake_outlined),
            suffixIcon: const Icon(Icons.calendar_month_outlined),
          ),
          child: Text(
            value == null ? '' : ManilaTime.calendarDate(value!),
            style: AppTextStyles.body,
          ),
        ),
      ),
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.value,
    required this.enabled,
    required this.error,
    required this.onChanged,
    required this.onOpenNotice,
  });

  final bool value;
  final bool enabled;
  final String? error;
  final ValueChanged<bool> onChanged;
  final VoidCallback onOpenNotice;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: value,
              onChanged: enabled ? (v) => onChanged(v ?? false) : null,
            ),
            Expanded(
              child: GestureDetector(
                onTap: enabled ? () => onChanged(!value) : null,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'I have read and accept the ALALAY privacy notice.',
                    style: AppTextStyles.body,
                  ),
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: TextButton.icon(
            onPressed: onOpenNotice,
            icon: const Icon(Icons.privacy_tip_outlined, size: 20),
            label: const Text('Read the privacy notice'),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              error!,
              style: AppTextStyles.body.copyWith(
                color: AppColors.errorForeground,
                fontSize: 13,
              ),
            ),
          ),
      ],
    );
  }
}
