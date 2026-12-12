import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/utils/reference_generator.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/cashier_list_repository.dart';
import '../../verify/presentation/verification_flow.dart';
import '../data/receipt_ocr_service.dart';

class CaptureReceiptScreen extends ConsumerStatefulWidget {
  const CaptureReceiptScreen({super.key});

  @override
  ConsumerState<CaptureReceiptScreen> createState() =>
      _CaptureReceiptScreenState();
}

class _CaptureReceiptScreenState extends ConsumerState<CaptureReceiptScreen> {
  final _picker = ImagePicker();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) unawaited(_recoverLostPhoto());
  }

  /// Android may end the activity while the camera app is open; the photo
  /// is then handed back on the next start.
  Future<void> _recoverLostPhoto() async {
    final response = await _picker.retrieveLostData();
    if (response.isEmpty || !mounted) return;
    final file = response.file;
    if (file != null) await _process(file);
  }

  Future<void> _pick(ImageSource source) async {
    setState(() => _error = null);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: AppConfig.receiptCaptureMaxEdge,
        maxHeight: AppConfig.receiptCaptureMaxEdge,
        imageQuality: 92,
        requestFullMetadata: false,
      );
      if (file != null) await _process(file);
    } on PlatformException catch (e) {
      setState(() {
        _error = switch (e.code) {
          'camera_access_denied' =>
            'Camera access is turned off. Allow it in the phone settings, '
                'or choose the photo from the gallery.',
          'photo_access_denied' =>
            'Photo access is turned off. Allow it in the phone settings, '
                'or take a photo.',
          _ => 'The photo could not be opened. Try again.',
        };
      });
    }
  }

  Future<void> _process(XFile file) async {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final outcome = await ref
          .read(receiptOcrServiceProvider)
          .process(file.path, session.establishment);
      if (!mounted) return;

      switch (outcome) {
        case OcrNeedsRetake(:final message):
          await _deleteQuietly(file.path);
          setState(() => _error = message);
        case OcrSuccess(:final result):
          String? path = file.path;
          Uint8List? bytes;
          if (!AppConfig.storeReceiptImage) {
            // Keep only the extracted values; the preview lives in memory
            // until this run ends.
            bytes = await file.readAsBytes();
            await _deleteQuietly(file.path);
            path = null;
          }
          ref
              .read(verificationFlowProvider.notifier)
              .setReceipt(
                ocr: result,
                imagePath: path,
                imageBytes: bytes,
                clientReference: ReferenceGenerator.generate(),
              );
          if (mounted) unawaited(context.push('/verify/receipt/confirm'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static Future<void> _deleteQuietly(String path) async {
    try {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } on FileSystemException {
      // Temporary file; the OS clears the cache eventually.
    }
  }

  @override
  Widget build(BuildContext context) {
    final valid = ref.watch(verificationFlowProvider.select((s) => s.valid));
    final cashier = ref.watch(currentCashierProvider);
    if (valid == null) return const SizedBox.shrink();
    final cardholder = valid.cardholder;

    return AppScaffold(
      title: 'Photograph the receipt',
      onBack: _busy ? null : () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surfaceTint,
              borderRadius: BorderRadius.circular(AppDimens.radiusCard),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  IdMasker.mask(cardholder.idNumber),
                  style: AppTextStyles.bodyStrong,
                ),
                CardTypeBadge(cardType: cardholder.cardType),
                Text(
                  'Cashier: ${cashier?.name ?? '—'}',
                  style: AppTextStyles.muted,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null) ...[
            StatusBanner(
              tone: BannerTone.error,
              title: 'Retake the photo',
              message: _error,
            ),
            const SizedBox(height: 16),
          ],
          AspectRatio(
            aspectRatio: 3 / 4,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.scannerBackground,
                borderRadius: BorderRadius.circular(AppDimens.radiusCard),
              ),
              padding: const EdgeInsets.all(24),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.scannerAccent, width: 2),
                ),
                child: Center(
                  child: _busy
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppColors.scannerAccent,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Reading the receipt…',
                              style: AppTextStyles.subtitle.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.receipt_long,
                                size: 56,
                                color: AppColors.scannerAccent,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Fit the whole receipt inside the frame',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.subtitle.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Flat surface, good light, total and '
                                'discount lines visible.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.body.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Take photo',
            icon: Icons.photo_camera_outlined,
            onPressed: _busy ? null : () => _pick(ImageSource.camera),
          ),
          const SizedBox(height: 10),
          OutlinedAppButton(
            label: 'From gallery',
            icon: Icons.photo_library_outlined,
            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
          ),
        ],
      ),
    );
  }
}
