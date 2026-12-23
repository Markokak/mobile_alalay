import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/scroll_into_view.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/l10n.dart';
import '../../data/auth_repository.dart';
import 'activation_problem.dart';
import 'pin_field.dart';

/// Activation, step 3: the cardholder makes a PIN, typed twice. Sends the
/// card, the consent and the PIN; the router opens Home when it is accepted.
class CreatePinStep extends ConsumerStatefulWidget {
  const CreatePinStep({
    super.key,
    required this.idNumber,
    required this.consent,
  });

  final String idNumber;
  final bool consent;

  @override
  ConsumerState<CreatePinStep> createState() => _CreatePinStepState();
}

class _CreatePinStepState extends ConsumerState<CreatePinStep> {
  final _formKey = GlobalKey<FormState>();
  final _problemKey = GlobalKey();
  final _pin = TextEditingController();
  final _again = TextEditingController();
  bool _visible = false;
  bool _busy = false;
  ActivationProblem? _problem;

  @override
  void dispose() {
    _pin.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await ref
          .read(authSessionProvider.notifier)
          .activate(
            idNumber: widget.idNumber,
            consent: widget.consent,
            pin: _pin.text,
          );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _problem = activationProblem(l10n, e, widget.idNumber));
      scrollIntoView(_problemKey);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final problem = _problem;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (problem != null)
            Padding(
              key: _problemKey,
              padding: const EdgeInsets.only(bottom: 16),
              child: StatusBanner(
                tone: BannerTone.error,
                title: problem.title,
                message: problem.message,
                liveRegion: true,
              ),
            ),
          Text(
            l10n.pinCreateBody(AppConfig.pinLength, AppConfig.pinValidDays),
            style: AppTextStyles.body.copyWith(color: context.palette.text),
          ),
          const SizedBox(height: 20),
          PinField(
            label: l10n.pinNewLabel,
            controller: _pin,
            enabled: !_busy,
            visible: _visible,
            onVisibleChanged: (v) => setState(() => _visible = v),
          ),
          const SizedBox(height: 16),
          PinField(
            label: l10n.pinAgainLabel,
            controller: _again,
            enabled: !_busy,
            visible: _visible,
            validator: (again) => again == _pin.text ? null : l10n.pinMismatch,
            onDone: _submit,
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: l10n.activateButton,
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
