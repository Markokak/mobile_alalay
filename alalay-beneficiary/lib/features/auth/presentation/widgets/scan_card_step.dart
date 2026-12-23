import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/l10n.dart';
import '../../data/auth_repository.dart';
import '../../data/qr_scanner_service.dart';
import '../../domain/card_qr_code.dart';
import 'activation_problem.dart';
import 'scan_frame.dart';

/// Activation, step 1: the camera reads the QR code on the printed card and
/// the server says whether that card can be used. The camera runs only while
/// a card can be scanned: not during the check, not behind a message and not
/// in the background.
class ScanCardStep extends ConsumerStatefulWidget {
  const ScanCardStep({super.key, required this.onAccepted});

  /// Called with the ID number of a card that can be activated.
  final ValueChanged<String> onAccepted;

  @override
  ConsumerState<ScanCardStep> createState() => _ScanCardStepState();
}

class _ScanCardStepState extends ConsumerState<ScanCardStep>
    with WidgetsBindingObserver {
  late final QrScannerService _scanner;
  StreamSubscription<String>? _subscription;
  bool _appActive = true;
  bool _checking = false;

  /// Shown in place of the camera until "Scan again".
  ActivationProblem? _problem;
  CameraFailure? _cameraFailure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scanner = ref.read(qrScannerFactoryProvider)();
    _subscription = _scanner.detections.listen(_onDetected);
    _syncAfterFrame();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    unawaited(_scanner.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    // Coming back from the phone's settings, the camera may be allowed now.
    // The permission question itself never gets here: it only makes the app
    // inactive.
    if (state == AppLifecycleState.paused && _cameraFailure != null) {
      setState(() => _cameraFailure = null);
    }
    _sync();
  }

  void _syncAfterFrame() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());

  Future<void> _sync() async {
    if (!mounted) return;
    final canScan =
        _appActive && !_checking && _problem == null && _cameraFailure == null;
    if (!canScan) return _scanner.stop();
    final failure = await _scanner.start();
    if (mounted && failure != null) setState(() => _cameraFailure = failure);
  }

  Future<void> _onDetected(String text) async {
    if (!mounted || _checking || _problem != null) return;
    final l10n = context.l10n;
    final idNumber = idNumberFromQrCode(text);
    if (idNumber == null) {
      _show((title: l10n.scanWrongCodeTitle, message: l10n.scanWrongCodeBody));
      return;
    }
    setState(() => _checking = true);
    unawaited(_sync());
    try {
      await ref.read(authRepositoryProvider).checkCard(idNumber);
      if (mounted) widget.onAccepted(idNumber);
    } on ApiException catch (e) {
      if (!mounted) return;
      _checking = false;
      _show(activationProblem(l10n, e, idNumber));
    }
  }

  void _show(ActivationProblem problem) {
    setState(() => _problem = problem);
    unawaited(_sync());
  }

  void _scanAgain() {
    setState(() {
      _problem = null;
      _cameraFailure = null;
    });
    _syncAfterFrame();
  }

  ActivationProblem? _problemNow(AppLocalizations l10n) =>
      switch (_cameraFailure) {
        CameraFailure.notAllowed => (
          title: l10n.scanPermissionTitle,
          message: l10n.scanPermissionBody,
        ),
        CameraFailure.other => (
          title: l10n.scanCameraTitle,
          message: l10n.scanCameraBody,
        ),
        null => _problem,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final problem = _problemNow(l10n);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (problem != null) ...[
          StatusBanner(
            tone: BannerTone.error,
            title: problem.title,
            message: problem.message,
            liveRegion: true,
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: _cameraFailure == null ? l10n.scanAgain : l10n.tryAgain,
            icon: Icons.qr_code_scanner,
            onPressed: _scanAgain,
          ),
        ],
        // Hidden, not removed, so the camera can start again.
        Visibility(
          visible: problem == null,
          maintainState: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CameraBox(scanner: _scanner, checking: _checking),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: _checking ? null : _scanner.toggleTorch,
                  icon: const Icon(Icons.flashlight_on_outlined),
                  label: Text(l10n.scanTorch),
                ),
              ),
              const SizedBox(height: 8),
              _NumberedLine(number: 1, text: l10n.scanStep1),
              _NumberedLine(number: 2, text: l10n.scanStep2),
              _NumberedLine(number: 3, text: l10n.scanStep3),
            ],
          ),
        ),
      ],
    );
  }
}

/// The camera in a dark frame with yellow corners.
class _CameraBox extends StatelessWidget {
  const _CameraBox({required this.scanner, required this.checking});

  final QrScannerService scanner;
  final bool checking;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return AspectRatio(
      aspectRatio: 1.1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ColoredBox(
          color: palette.scanner,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                label: l10n.scanCameraSemantics,
                child: scanner.buildPreview(),
              ),
              const IgnorePointer(child: ScanFrame()),
              if (checking)
                ColoredBox(
                  color: palette.scanner.withValues(alpha: 0.85),
                  child: Center(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: palette.scannerAccent,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.scanChecking,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.subtitle.copyWith(
                              color: palette.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberedLine extends StatelessWidget {
  const _NumberedLine({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: const EdgeInsets.all(4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.tint,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$number',
                style: AppTextStyles.label.copyWith(color: palette.primary),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  text,
                  style: AppTextStyles.body.copyWith(color: palette.text),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
