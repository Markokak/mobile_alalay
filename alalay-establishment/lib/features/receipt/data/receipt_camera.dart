import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/config/app_config.dart';

enum ReceiptCameraFailure { accessDenied, unavailable }

class ReceiptCameraException implements Exception {
  const ReceiptCameraException(this.failure);
  final ReceiptCameraFailure failure;
}

/// Takes the receipt photo with the phone camera. Camera only: the cashier
/// photographs the receipt at the counter, so there is no gallery.
abstract interface class ReceiptCamera {
  /// Opens the camera. Returns the photo's temporary file path, or null when
  /// the cashier closes the camera without a photo.
  Future<String?> takePhoto();

  /// Android may close the app while the camera is open; the photo is then
  /// handed back on the next start. Null when there is none.
  Future<String?> recoverLostPhoto();
}

class ImagePickerReceiptCamera implements ReceiptCamera {
  ImagePickerReceiptCamera([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> takePhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: AppConfig.receiptCaptureMaxEdge,
        maxHeight: AppConfig.receiptCaptureMaxEdge,
        imageQuality: 92,
        requestFullMetadata: false,
      );
      return file?.path;
    } on PlatformException catch (e) {
      throw ReceiptCameraException(
        e.code == 'camera_access_denied'
            ? ReceiptCameraFailure.accessDenied
            : ReceiptCameraFailure.unavailable,
      );
    }
  }

  @override
  Future<String?> recoverLostPhoto() async {
    if (!Platform.isAndroid) return null;
    final response = await _picker.retrieveLostData();
    if (response.isEmpty) return null;
    return response.file?.path;
  }
}

/// Overridable in tests.
final receiptCameraProvider = Provider<ReceiptCamera>(
  (ref) => ImagePickerReceiptCamera(),
);

/// Deletes a temporary photo; missing files are fine.
Future<void> deleteQuietly(String? path) async {
  if (path == null) return;
  try {
    final f = File(path);
    if (f.existsSync()) await f.delete();
  } on FileSystemException {
    // Temporary file; the OS clears the cache eventually.
  }
}
