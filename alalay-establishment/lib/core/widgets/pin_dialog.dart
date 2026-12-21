import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/cashier/data/establishment_repository.dart';
import '../config/app_config.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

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
    final lockout = ref.read(pinLockoutProvider);
    if (lockout.isLocked || _busy) return;

    final pin = _controller.text;
    if (pin.length < AppConfig.pinMinLength ||
        pin.length > AppConfig.pinMaxLength) {
      setState(
        () => _error =
            'Enter ${AppConfig.pinMinLength} to ${AppConfig.pinMaxLength} digits.',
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
                ? 'Wrong PIN.'
                : 'Wrong PIN. $attemptsRemaining '
                      '${attemptsRemaining == 1 ? 'try' : 'tries'} left.',
          );
        case PinLocked(:final retryAfter):
          await lockout.lockFor(retryAfter);
          _controller.clear();
          if (mounted) setState(() => _error = null);
          _startTickerIfLocked();
      }
    } on ApiException catch (e) {
      // Connection problems do not count as wrong tries.
      if (mounted) setState(() => _error = e.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockout = ref.watch(pinLockoutProvider);
    final locked = lockout.isLocked;
    final seconds = lockout.remaining.inSeconds + 1;

    return AlertDialog(
      title: const Text('Enter establishment PIN'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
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
              labelText: 'PIN',
              counterText: '',
              prefixIcon: Icon(Icons.pin_outlined, semanticLabel: 'PIN'),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (locked) ...[
            const SizedBox(height: 12),
            Text(
              'Too many wrong tries. Try again in $seconds s.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.errorForeground,
              ),
            ),
          ] else if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AppTextStyles.body.copyWith(
                color: AppColors.errorForeground,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: locked || _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Confirm'),
        ),
      ],
    );
  }
}
