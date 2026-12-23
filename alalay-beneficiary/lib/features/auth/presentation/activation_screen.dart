import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../l10n/l10n.dart';
import 'widgets/consent_step.dart';
import 'widgets/create_pin_step.dart';
import 'widgets/scan_card_step.dart';

enum _Step { scan, consent, pin }

/// Activation (BM-1) in three steps: scan the QR code on the printed card,
/// accept the privacy notice, make a PIN. Nothing about the cardholder is
/// shown or received before the last step. The scanned ID number is kept only
/// while this screen is open.
class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key});

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  var _step = _Step.scan;
  String _idNumber = '';
  bool _consent = false;

  void _goTo(_Step step) => setState(() => _step = step);

  void _back() => switch (_step) {
    _Step.scan => context.pop(),
    _Step.consent => _goTo(_Step.scan),
    _Step.pin => _goTo(_Step.consent),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      // The phone's back button also goes back one step.
      canPop: _step == _Step.scan,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppScaffold(
        key: ValueKey(_step), // each step starts at the top of the page
        title: switch (_step) {
          _Step.scan => l10n.scanTitle,
          _Step.consent => l10n.consentTitle,
          _Step.pin => l10n.pinCreateTitle,
        },
        onBack: _back,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.activateStep(_step.index + 1, _Step.values.length),
              style: AppTextStyles.label.copyWith(
                color: context.palette.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            switch (_step) {
              _Step.scan => ScanCardStep(
                onAccepted: (idNumber) {
                  _idNumber = idNumber;
                  _consent = false;
                  _goTo(_Step.consent);
                },
              ),
              _Step.consent => ConsentStep(
                accepted: _consent,
                onAcceptedChanged: (v) => setState(() => _consent = v),
                onContinue: () => _goTo(_Step.pin),
              ),
              _Step.pin => CreatePinStep(
                idNumber: _idNumber,
                consent: _consent,
              ),
            },
          ],
        ),
      ),
    );
  }
}
