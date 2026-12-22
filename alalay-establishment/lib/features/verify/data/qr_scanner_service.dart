import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

enum QrScannerFailure { permissionDenied, unsupported, other }

/// Camera QR scanner. One instance per scanner view; call [dispose] when the
/// view goes away.
abstract class QrScannerService {
  /// Raw QR payloads, de-duplicated and debounced. Nothing is emitted while
  /// the scanner is stopped.
  Stream<String> get detections;

  /// Camera preview. [errorBuilder] renders permission and hardware errors.
  Widget buildPreview({
    required Widget Function(BuildContext context, QrScannerFailure failure)
    errorBuilder,
  });

  Future<void> start();
  Future<void> stop();
  Future<void> toggleTorch();
  Future<void> dispose();
}

/// Production scanner backed by `mobile_scanner`, restricted to QR codes.
class MobileScannerQrService implements QrScannerService {
  MobileScannerQrService({this.debounce = const Duration(seconds: 2)}) {
    _subscription = _controller.barcodes.listen(_onCapture);
  }

  final Duration debounce;

  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  final StreamController<String> _detections =
      StreamController<String>.broadcast();
  StreamSubscription<BarcodeCapture>? _subscription;

  bool _running = false;
  bool _disposed = false;
  String? _lastValue;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Stream<String> get detections => _detections.stream;

  void _onCapture(BarcodeCapture capture) {
    if (!_running || _disposed) return;
    for (final barcode in capture.barcodes) {
      if (barcode.format != BarcodeFormat.qrCode) continue;
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      final now = DateTime.now();
      if (value == _lastValue && now.difference(_lastAt) < debounce) return;
      _lastValue = value;
      _lastAt = now;
      _detections.add(value);
      return;
    }
  }

  @override
  Widget buildPreview({
    required Widget Function(BuildContext, QrScannerFailure) errorBuilder,
  }) {
    return MobileScanner(
      controller: _controller,
      fit: BoxFit.cover,
      // Transparent while the camera starts, so the dark blue scanner area
      // shows instead of the package's black box.
      placeholderBuilder: (_) => const SizedBox.expand(),
      errorBuilder: (context, error) =>
          errorBuilder(context, switch (error.errorCode) {
            MobileScannerErrorCode.permissionDenied =>
              QrScannerFailure.permissionDenied,
            MobileScannerErrorCode.unsupported => QrScannerFailure.unsupported,
            _ => QrScannerFailure.other,
          }),
    );
  }

  @override
  Future<void> start() async {
    if (_disposed) return;
    _running = true;
    final state = _controller.value;
    if (state.isRunning || state.isStarting) return;
    try {
      await _controller.start();
    } on MobileScannerException {
      // Rendered by the preview's errorBuilder.
    }
  }

  @override
  Future<void> stop() async {
    _running = false;
    if (_disposed) return;
    // Allow the same card to be scanned again after a restart.
    _lastValue = null;
    try {
      await _controller.stop();
    } on MobileScannerException {
      // Already stopped.
    }
  }

  @override
  Future<void> toggleTorch() async {
    if (_disposed || !_controller.value.isRunning) return;
    try {
      await _controller.toggleTorch();
    } on MobileScannerException {
      // Device without a torch.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _running = false;
    await _subscription?.cancel();
    await _detections.close();
    await _controller.dispose();
  }
}

/// Creates a scanner for a view. Overridable in tests.
final qrScannerFactoryProvider = Provider<QrScannerService Function()>(
  (ref) => MobileScannerQrService.new,
);
