import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../l10n/l10n.dart';
import '../data/qr_scanner_service.dart';
import 'verification_flow.dart';
import 'verify_screen.dart';

/// "Scan ID" tab (design 03): the camera in a dark frame with yellow
/// corners. The camera runs only while this view is on screen at `/verify`,
/// the app is in the foreground and no check is in progress.
class ScanQrView extends ConsumerStatefulWidget {
  const ScanQrView({super.key, this.header});

  /// Shown above the camera, scrolling with it (the Verify tabs).
  final Widget? header;

  @override
  ConsumerState<ScanQrView> createState() => _ScanQrViewState();
}

class _ScanQrViewState extends ConsumerState<ScanQrView>
    with WidgetsBindingObserver {
  late final QrScannerService _scanner;
  StreamSubscription<String>? _subscription;
  GoRouter? _router;
  bool _appActive = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scanner = ref.read(qrScannerFactoryProvider)();
    _subscription = _scanner.detections.listen(_onDetected);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_sync);
      _router = router..routerDelegate.addListener(_sync);
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router?.routerDelegate.removeListener(_sync);
    unawaited(_subscription?.cancel());
    unawaited(_scanner.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _appActive = true;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _appActive = false;
    }
    _sync();
  }

  bool get _onVerifyRoot {
    final router = _router;
    if (router == null) return false;
    return router.state.matchedLocation == VerifyRoutes.root;
  }

  void _sync() {
    if (!mounted) return;
    if (_appActive && !_busy && _onVerifyRoot) {
      unawaited(_scanner.start());
    } else {
      unawaited(_scanner.stop());
    }
  }

  Future<void> _onDetected(String payload) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    await _scanner.stop();
    if (!mounted) return;
    try {
      await runVerification(context, ref, idNumber: idFromQrPayload(payload));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        // After the result route is in place, so the camera stays off.
        WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final header = widget.header;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        12,
        AppDimens.pagePadding,
        24,
      ),
      children: [
        if (header != null) ...[header, const SizedBox(height: 12)],
        AspectRatio(
          // Design 03: the camera area is a little wider than tall.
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
                    child: _scanner.buildPreview(
                      errorBuilder: (context, failure) =>
                          _ScannerError(failure: failure),
                    ),
                  ),
                  const IgnorePointer(child: ScanFrame(animate: true)),
                  if (_busy)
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
                                style: AppTextStyles.subtitle.copyWith(
                                  color: Colors.white,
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
        ),
        // Below the camera, so it never covers the yellow corners.
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: _busy ? null : _scanner.toggleTorch,
            icon: const Icon(Icons.flashlight_on_outlined),
            label: Text(l10n.scanTorch),
          ),
        ),
        const SizedBox(height: 8),
        _Step(number: 1, text: l10n.scanStep1),
        _Step(number: 2, text: l10n.scanStep2),
        _Step(number: 3, text: l10n.scanStep3),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});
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
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.tint,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$number',
                style: AppTextStyles.badge.copyWith(color: palette.primary),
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

class _ScannerError extends ConsumerWidget {
  const _ScannerError({required this.failure});
  final QrScannerFailure failure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final palette = context.palette;
    final message = switch (failure) {
      QrScannerFailure.permissionDenied => l10n.scanPermissionDenied,
      QrScannerFailure.unsupported => l10n.scanUnsupported,
      QrScannerFailure.other => l10n.scanCameraFailed,
    };
    return ColoredBox(
      color: palette.scanner,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.no_photography_outlined,
              color: palette.scannerAccent,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: l10n.verifyTabType,
              icon: Icons.keyboard_outlined,
              onPressed: () => ref
                  .read(verificationFlowProvider.notifier)
                  .setMode(VerifyMode.manual),
            ),
          ],
        ),
      ),
    );
  }
}

/// Yellow corner marks on the dark camera area, with an optional moving
/// scan line. Used by the QR scanner and the receipt photo frame.
class ScanFrame extends StatefulWidget {
  const ScanFrame({super.key, this.animate = false, this.aspectRatio = 1});

  final bool animate;

  /// Width / height of the marked area (receipts are taller than wide).
  final double aspectRatio;

  @override
  State<ScanFrame> createState() => _ScanFrameState();
}

class _ScanFrameState extends State<ScanFrame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respect the system "reduce motion" setting.
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.scannerAccent;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth * 0.78;
        final maxH = constraints.maxHeight * 0.78;
        var w = maxW;
        var h = w / widget.aspectRatio;
        if (h > maxH) {
          h = maxH;
          w = h * widget.aspectRatio;
        }
        return Center(
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _CornerPainter(accent)),
                ),
                if (widget.animate)
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => Positioned(
                      left: 12,
                      right: 12,
                      top: 12 + (h - 24) * _controller.value,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          color: accent,
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.6),
                              blurRadius: 8,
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
      },
    );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const len = 28.0;
    final w = size.width;
    final h = size.height;
    canvas
      ..drawPath(
        Path()
          ..moveTo(0, len)
          ..lineTo(0, 0)
          ..lineTo(len, 0),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(w - len, 0)
          ..lineTo(w, 0)
          ..lineTo(w, len),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(0, h - len)
          ..lineTo(0, h)
          ..lineTo(len, h),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(w - len, h)
          ..lineTo(w, h)
          ..lineTo(w, h - len),
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) =>
      oldDelegate.color != color;
}
