import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Why the camera could not start.
enum CameraFailure { notAllowed, other }

/// Camera QR scanner. One instance per scanner view; call [dispose] when the
/// view goes away.
abstract class QrScannerService {
  /// The text of each QR code. Nothing is emitted while the scanner is
  /// stopped, and the same code only once until it is started again.
  Stream<String> get detections;

  /// Camera picture. Keep it in the widget tree while the scanner is used.
  Widget buildPreview();

  /// Asks for the camera permission when needed. Returns why the camera could
  /// not start, or null.
  Future<CameraFailure?> start();
  Future<void> stop();
  Future<void> toggleTorch();
  Future<void> dispose();
}

/// Production scanner backed by `mobile_scanner`, restricted to QR codes.
class MobileScannerQrService implements QrScannerService {
  MobileScannerQrService() {
    _subscription = _controller.barcodes.listen(_onCapture);
  }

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

  @override
  Stream<String> get detections => _detections.stream;

  void _onCapture(BarcodeCapture capture) {
    if (!_running || _disposed) return;
    for (final barcode in capture.barcodes) {
      final text = barcode.rawValue?.trim() ?? '';
      if (text.isEmpty) continue;
      _detections.add(text);
      return;
    }
  }

  @override
  Widget buildPreview() => MobileScanner(
    controller: _controller,
    fit: BoxFit.cover,
    // Transparent, so the dark blue scanner area shows while the camera
    // starts. A camera that cannot start is explained by the page.
    placeholderBuilder: (_) => const SizedBox.expand(),
    errorBuilder: (_, _) => const SizedBox.expand(),
  );

  @override
  Future<CameraFailure?> start() async {
    if (_disposed) return null;
    _running = true;
    final state = _controller.value;
    if (state.isRunning || state.isStarting) return null;
    try {
      await _controller.start();
      return _failure(_controller.value.error);
    } on MobileScannerException catch (e) {
      return _failure(e);
    }
  }

  static CameraFailure? _failure(MobileScannerException? error) =>
      switch (error?.errorCode) {
        null => null,
        MobileScannerErrorCode.permissionDenied => CameraFailure.notAllowed,
        _ => CameraFailure.other,
      };

  @override
  Future<void> stop() async {
    _running = false;
    if (_disposed) return;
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
      // Phone without a flashlight.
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
