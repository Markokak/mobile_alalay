import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/scroll_into_view.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../verify/presentation/scan_qr_view.dart';
import '../../verify/presentation/verification_flow.dart';
import '../data/receipt_camera.dart';
import 'widgets/receipt_widgets.dart';

/// Step 1 of recording a discount (design 12): photograph the receipt.
/// Camera only, because the cashier takes the photo at the counter. The
/// values are read from the photo before anything is saved.
class CaptureReceiptScreen extends ConsumerStatefulWidget {
  const CaptureReceiptScreen({super.key});

  @override
  ConsumerState<CaptureReceiptScreen> createState() =>
      _CaptureReceiptScreenState();
}

class _CaptureReceiptScreenState extends ConsumerState<CaptureReceiptScreen> {
  bool _busy = false;
  ReceiptCameraFailure? _failure;
  final _failureKey = GlobalKey();
  bool _lostPhotoDropped = false;

  @override
  void initState() {
    super.initState();
    unawaited(_dropLostPhoto());
  }

  /// Android may close the app while the camera is open and hand the photo
  /// back on the next start. The card check it belonged to was not kept, so
  /// the photo cannot be matched to this cardholder: it is deleted.
  Future<void> _dropLostPhoto() async {
    try {
      final lost = await ref.read(receiptCameraProvider).recoverLostPhoto();
      if (lost == null) return;
      await deleteQuietly(lost);
      if (mounted) setState(() => _lostPhotoDropped = true);
    } on Object {
      // Nothing to recover.
    }
  }

  Future<void> _takePhoto() async {
    setState(() {
      _busy = true;
      _failure = null;
      _lostPhotoDropped = false;
    });
    try {
      final path = await ref.read(receiptCameraProvider).takePhoto();
      if (path == null || !mounted) return;
      ref.read(verificationFlowProvider.notifier).setPhoto(path);
      unawaited(context.push(VerifyRoutes.preview));
    } on ReceiptCameraException catch (e) {
      if (!mounted) return;
      setState(() => _failure = e.failure);
      scrollIntoView(_failureKey);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final valid = ref.watch(verificationFlowProvider.select((s) => s.valid));
    if (valid == null) return const SizedBox.shrink();

    return AppScaffold(
      title: l10n.captureTitle,
      onBack: _busy ? null : () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardholderStrip(cardholder: valid.cardholder),
          const SizedBox(height: 16),
          if (_lostPhotoDropped) ...[
            StatusBanner(
              tone: BannerTone.info,
              icon: Icons.photo_camera_outlined,
              title: l10n.captureLostPhotoTitle,
              message: l10n.captureLostPhotoBody,
              liveRegion: true,
            ),
            const SizedBox(height: 16),
          ],
          if (_failure != null) ...[
            StatusBanner(
              key: _failureKey,
              tone: BannerTone.error,
              icon: Icons.no_photography_outlined,
              title: l10n.captureCameraTitle,
              message: _failure == ReceiptCameraFailure.accessDenied
                  ? l10n.captureCameraDenied
                  : l10n.captureCameraFailed,
              liveRegion: true,
            ),
            const SizedBox(height: 16),
          ],
          _ReceiptFrame(caption: l10n.captureFrameHint),
          const SizedBox(height: 16),
          PrimaryButton(
            label: l10n.captureTakePhoto,
            icon: Icons.photo_camera_outlined,
            loading: _busy,
            onPressed: _takePhoto,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.captureTips,
            style: AppTextStyles.body.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// The dark frame with yellow corners and a caption under them, as in the
/// design. It only guides the cashier; the photo is taken by the camera.
class _ReceiptFrame extends StatelessWidget {
  const _ReceiptFrame({required this.caption});

  final String caption;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) => Container(
        decoration: BoxDecoration(
          color: palette.scanner,
          borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: constraints.maxWidth * 0.6,
                child: const ScanFrame(aspectRatio: 0.8),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              caption,
              textAlign: TextAlign.center,
              style: AppTextStyles.subtitle.copyWith(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
