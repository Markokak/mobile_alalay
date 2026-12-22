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
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/photo_zoom_dialog.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../../l10n/l10n.dart';
import '../../auth/data/auth_repository.dart';
import '../../verify/presentation/verification_flow.dart';
import '../data/receipt_camera.dart';
import '../data/receipt_ocr_service.dart';
import 'widgets/receipt_widgets.dart';

/// Step 2 (design 13): the photo just taken, with Retake, and "Read
/// receipt", which reads the values on this phone. An unclear photo gets
/// one retake; when the retake is also unclear, the cashier types the values
/// instead and the record is saved for review with the photo attached.
class ReceiptPreviewScreen extends ConsumerStatefulWidget {
  const ReceiptPreviewScreen({super.key});

  @override
  ConsumerState<ReceiptPreviewScreen> createState() =>
      _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends ConsumerState<ReceiptPreviewScreen> {
  bool _reading = false;
  bool _retaking = false;
  ReceiptCameraFailure? _failure;
  final _messageKey = GlobalKey();

  /// The photo on screen, kept while the page closes after the flow
  /// dropped it.
  String? _shownPath;

  bool get _busy => _reading || _retaking;

  Future<void> _read() async {
    final path = ref.read(verificationFlowProvider).photoPath;
    final session = ref.read(authSessionProvider);
    if (path == null || session == null) return;
    setState(() {
      _reading = true;
      _failure = null;
    });
    try {
      final outcome = await ref
          .read(receiptOcrServiceProvider)
          .process(path, session.establishment);
      if (!mounted) return;
      final flow = ref.read(verificationFlowProvider.notifier);
      switch (outcome) {
        case OcrSuccess(:final result):
          flow.setRead(result);
          unawaited(context.push(VerifyRoutes.check));
        case OcrUnclear(:final reason, :final categories):
          flow.markUnclear(reason, categories);
          scrollIntoView(_messageKey);
      }
    } finally {
      if (mounted) setState(() => _reading = false);
    }
  }

  /// Opens the camera at once; the new photo replaces this one.
  Future<void> _retake() async {
    setState(() {
      _retaking = true;
      _failure = null;
    });
    try {
      final path = await ref.read(receiptCameraProvider).takePhoto();
      if (path == null || !mounted) return;
      final old = ref.read(verificationFlowProvider).photoPath;
      ref.read(verificationFlowProvider.notifier).setPhoto(path);
      if (old != path) await deleteQuietly(old);
    } on ReceiptCameraException catch (e) {
      if (!mounted) return;
      setState(() => _failure = e.failure);
      scrollIntoView(_messageKey);
    } finally {
      if (mounted) setState(() => _retaking = false);
    }
  }

  void _typeValues() {
    ref.read(verificationFlowProvider.notifier).startTyping();
    if (ref.read(verificationFlowProvider).typingValues) {
      unawaited(context.push(VerifyRoutes.check));
    }
  }

  /// Back to the camera step; this photo is deleted.
  void _back() {
    if (_busy) return;
    final path = ref.read(verificationFlowProvider).photoPath;
    ref.read(verificationFlowProvider.notifier).clearPhoto();
    unawaited(deleteQuietly(path));
    context.pop();
  }

  static String _advice(AppLocalizations l10n, UnclearReason reason) =>
      switch (reason) {
        UnclearReason.tooDark => l10n.unclearTooDark,
        UnclearReason.tooBright => l10n.unclearTooBright,
        UnclearReason.tooSmall => l10n.unclearTooSmall,
        UnclearReason.unreadable => l10n.unclearUnreadable,
        UnclearReason.notEnoughText => l10n.unclearNotEnoughText,
        UnclearReason.valuesMissing => l10n.unclearValuesMissing,
        UnclearReason.discountAboveTotal => l10n.unclearDiscountAboveTotal,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final flow = ref.watch(verificationFlowProvider);
    final valid = flow.valid;
    final path = flow.photoPath ?? _shownPath;
    if (valid == null || path == null) return const SizedBox.shrink();
    _shownPath = path;

    final unclear = flow.lastUnclear;
    final typeInstead = unclear != null && flow.photoAttemptsUsed;

    // The main step stays in view above the bottom bar; the other choice
    // sits under the photo.
    final Widget mainButton;
    final Widget? otherButton;
    if (unclear == null) {
      mainButton = PrimaryButton(
        label: l10n.previewRead,
        icon: Icons.document_scanner_outlined,
        loading: _reading,
        loadingLabel: l10n.previewReading,
        onPressed: _retaking ? null : _read,
      );
      otherButton = OutlinedAppButton(
        label: l10n.previewRetake,
        icon: Icons.photo_camera_outlined,
        onPressed: _busy ? null : _retake,
      );
    } else if (typeInstead) {
      mainButton = PrimaryButton(
        label: l10n.typeValues,
        icon: Icons.keyboard_outlined,
        onPressed: _busy ? null : _typeValues,
      );
      otherButton = OutlinedAppButton(
        label: l10n.retakePhoto,
        icon: Icons.photo_camera_outlined,
        onPressed: _busy ? null : _retake,
      );
    } else {
      mainButton = PrimaryButton(
        label: l10n.retakePhoto,
        icon: Icons.photo_camera_outlined,
        loading: _retaking,
        onPressed: _reading ? null : _retake,
      );
      otherButton = null;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppScaffold(
        title: l10n.previewTitle,
        onBack: _back,
        bottom: mainButton,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CardholderStrip(cardholder: valid.cardholder),
            const SizedBox(height: 16),
            Column(
              key: _messageKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_failure != null) ...[
                  StatusBanner(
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
                if (unclear != null) ...[
                  StatusBanner(
                    tone: BannerTone.warning,
                    icon: Icons.blur_on,
                    title: typeInstead
                        ? l10n.unclearAgainTitle
                        : l10n.unclearTitle,
                    message:
                        '${_advice(l10n, unclear)} '
                        '${typeInstead ? l10n.unclearTypeBody : l10n.unclearRetakeBody}',
                    liveRegion: true,
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
            _PhotoBox(path: path, reading: _reading),
            const SizedBox(height: 16),
            if (otherButton != null) ...[
              otherButton,
              const SizedBox(height: 16),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.phone_android,
                  size: 20,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.previewOnDevice,
                    style: AppTextStyles.body.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The photo in the tinted box of the design. Tapping it opens it full
/// screen with zoom, so the cashier can check that the text is sharp.
class _PhotoBox extends StatelessWidget {
  const _PhotoBox({required this.path, required this.reading});

  final String path;
  final bool reading;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.tint,
        borderRadius: BorderRadius.circular(AppDimens.radiusCard),
        border: Border.fromBorderSide(palette.borderSide),
      ),
      child: Stack(
        children: [
          ZoomablePhoto(
            // With the padding, about the box height of design 13; tap to
            // see the photo full size.
            height: 300,
            enabled: !reading,
            semanticLabel: l10n.previewPhotoSemantics,
            tapHint: l10n.checkViewPhoto,
            zoomed: ReceiptPhotoImage(path: path),
            child: ReceiptPhotoImage(path: path),
          ),
          if (reading)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppDimens.radiusInput),
                child: ColoredBox(
                  color: palette.scanner.withValues(alpha: 0.72),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: palette.scannerAccent),
                        const SizedBox(height: 12),
                        Text(
                          l10n.previewReading,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.subtitle.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
