import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/cashier/data/establishment_repository.dart';
import '../../l10n/l10n.dart';
import '../config/app_config.dart';
import '../network/api_exception.dart';
import '../theme/app_palette.dart';
import '../theme/app_text_styles.dart';
import 'form_fields.dart';
import 'outlined_app_button.dart';
import 'primary_button.dart';

/// Asks for the establishment PIN. Resolves to true when the server accepts
/// it; the server's PIN token is then held by [pinUnlockProvider]. The server
/// counts wrong tries and locks entry; the dialog shows its countdown.
Future<bool> showPinDialog(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _PinDialog(),
  );
  return ok ?? false;
}

class _PinDialog extends ConsumerStatefulWidget {
  const _PinDialog();

  @override
  ConsumerState<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends ConsumerState<_PinDialog> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _startTickerIfLocked();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTickerIfLocked() {
    final lockout = ref.read(pinLockoutProvider);
    if (!lockout.isLocked) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (!lockout.isLocked) {
        t.cancel();
        setState(() => _error = null);
      } else {
        setState(() {});
      }
    });
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    final lockout = ref.read(pinLockoutProvider);
    if (lockout.isLocked || _busy) return;

    final pin = _controller.text;
    if (pin.length < AppConfig.pinMinLength ||
        pin.length > AppConfig.pinMaxLength) {
      setState(
        () => _error = l10n.pinLengthError(
          AppConfig.pinMinLength,
          AppConfig.pinMaxLength,
        ),
      );
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = ref.read(authSessionProvider);
      if (session == null) return;
      final result = await ref
          .read(establishmentRepositoryProvider)
          .verifyPin(session.establishment.id, pin);
      if (!mounted) return;
      switch (result) {
        case PinAccepted():
          await lockout.recordSuccess();
          ref.read(pinUnlockProvider.notifier).unlock(result);
          if (mounted) Navigator.of(context).pop(true);
        case PinRejected(:final attemptsRemaining):
          _controller.clear();
          setState(
            () => _error = attemptsRemaining == null
                ? l10n.pinWrong
                : l10n.pinWrongTriesLeft(attemptsRemaining),
          );
        case PinLocked(:final retryAfter):
          await lockout.lockFor(retryAfter);
          _controller.clear();
          if (mounted) setState(() => _error = null);
          _startTickerIfLocked();
      }
    } on ApiException catch (e) {
      // Connection problems do not count as wrong tries.
      if (mounted) setState(() => _error = l10n.apiError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final lockout = ref.watch(pinLockoutProvider);
    final locked = lockout.isLocked;
    final seconds = lockout.remaining.inSeconds + 1;
    final message = locked ? l10n.pinLocked(seconds) : _error;

    return AlertDialog(
      title: Text(l10n.pinTitle),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.pinBody),
          const SizedBox(height: 16),
          LabeledField(
            label: l10n.pinLabel,
            child: TextField(
              controller: _controller,
              autofocus: true,
              enabled: !locked && !_busy,
              obscureText: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              maxLength: AppConfig.pinMaxLength,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: AppTextStyles.subtitle.copyWith(letterSpacing: 8),
              decoration: const InputDecoration(
                counterText: '',
                prefixIcon: Icon(Icons.pin_outlined),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error_outline, color: palette.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message,
                      style: AppTextStyles.bodyStrong.copyWith(
                        color: palette.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: l10n.confirm,
            loading: _busy,
            loadingLabel: l10n.pinChecking,
            onPressed: locked ? null : _submit,
          ),
          const SizedBox(height: 10),
          OutlinedAppButton(
            label: l10n.cancel,
            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
