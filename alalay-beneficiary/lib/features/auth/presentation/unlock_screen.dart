import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../core/widgets/whole_word_text.dart';
import '../../../l10n/l10n.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_hero.dart';
import 'widgets/pin_field.dart';

/// Asks for the PIN once every 7 days, before anything about the cardholder
/// is shown. The server checks it, so this page needs internet.
class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  final _formKey = GlobalKey<FormState>();
  final _errorKey = GlobalKey();
  final _pin = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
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
      await ref.read(authSessionProvider.notifier).enterPin(_pin.text);
      // The router opens Home.
    } on ApiException catch (e) {
      if (!mounted) return;
      if (!e.isConnectivity) _pin.clear();
      setState(() => _error = _errorText(l10n, e));
      scrollIntoView(_errorKey);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _errorText(AppLocalizations l10n, ApiException e) =>
      switch ((e.code, e.details)) {
        ('PIN_INVALID', {'attemptsRemaining': final int left}) =>
          l10n.unlockWrong(left),
        ('PIN_LOCKED', {'retryAfterSeconds': final int seconds}) =>
          l10n.unlockLocked((seconds / 60).ceil()),
        _ => l10n.apiError(e),
      };

  /// A forgotten PIN is replaced by activating again with the card.
  Future<void> _forgot() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_reset, size: 32),
        title: Text(l10n.unlockForgotTitle),
        content: Text(l10n.unlockForgotBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.continueButton),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(authSessionProvider.notifier).logout();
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
            const AuthHero(compact: true),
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
                    if (_error != null)
                      Padding(
                        key: _errorKey,
                        padding: const EdgeInsets.only(bottom: 16),
                        child: StatusBanner(
                          tone: BannerTone.error,
                          title: _error!,
                          liveRegion: true,
                        ),
                      ),
                    Semantics(
                      header: true,
                      child: WholeWordText(
                        l10n.unlockTitle,
                        style: AppTextStyles.headline.copyWith(
                          color: palette.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.unlockBody(AppConfig.pinValidDays),
                      style: AppTextStyles.body.copyWith(color: palette.text),
                    ),
                    const SizedBox(height: 20),
                    PinField(
                      label: l10n.unlockPinLabel,
                      controller: _pin,
                      enabled: !_busy,
                      visible: _visible,
                      onVisibleChanged: (v) => setState(() => _visible = v),
                      onDone: _submit,
                    ),
                    const SizedBox(height: 24),
                    PrimaryButton(
                      label: l10n.unlockButton,
                      loading: _busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _busy ? null : _forgot,
                      child: Text(
                        l10n.unlockForgot,
                        textAlign: TextAlign.center,
                      ),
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
