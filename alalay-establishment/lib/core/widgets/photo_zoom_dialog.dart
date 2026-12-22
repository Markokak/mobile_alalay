import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

/// Opens a photo almost full screen with pinch zoom and a Close button.
/// Zoom lives here rather than inside scrolling pages, where pinch and
/// scroll gestures would fight.
Future<void> showPhotoZoomDialog(
  BuildContext context, {
  required Widget child,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      final palette = context.palette;
      return Dialog(
        insetPadding: const EdgeInsets.all(12),
        clipBehavior: Clip.antiAlias,
        backgroundColor: palette.card,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(child: child),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton.filled(
                tooltip: context.l10n.close,
                style: IconButton.styleFrom(
                  minimumSize: const Size(
                    AppDimens.minTapTarget,
                    AppDimens.minTapTarget,
                  ),
                ),
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// A photo that opens [showPhotoZoomDialog] when tapped, with a zoom badge
/// in the corner. Read as one button.
class ZoomablePhoto extends StatelessWidget {
  const ZoomablePhoto({
    super.key,
    required this.child,
    required this.zoomed,
    required this.semanticLabel,
    required this.tapHint,
    this.height = 340,
    this.enabled = true,
  });

  /// The photo as shown on the page.
  final Widget child;

  /// The photo as shown in the zoom dialog.
  final Widget zoomed;
  final String semanticLabel;
  final String tapHint;
  final double height;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      onTapHint: tapHint,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled
            ? () => showPhotoZoomDialog(context, child: zoomed)
            : null,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppDimens.radiusInput),
          child: SizedBox(
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: palette.card, child: child),
                if (enabled)
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: CircleAvatar(
                      radius: 22,
                      backgroundColor: palette.scanner.withValues(alpha: 0.75),
                      child: const Icon(Icons.zoom_in, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
