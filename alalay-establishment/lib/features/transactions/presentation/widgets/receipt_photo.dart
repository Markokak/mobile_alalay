import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/outlined_app_button.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/discount_transaction.dart';

/// The receipt photo of a record: the copy kept on this phone when there
/// is one, otherwise the photo from the API (`receiptImageUrl`), loaded
/// with the session token.
class ReceiptPhoto extends ConsumerStatefulWidget {
  const ReceiptPhoto({super.key, required this.path, this.loadedBuilder});

  /// A file path on this phone or the API path of the photo.
  final String path;

  /// Wraps the photo once it is on screen (to open it zoomed). The loading
  /// and error messages are not wrapped, so their "Try again" stays a
  /// button of its own.
  final Widget Function(Widget photo)? loadedBuilder;

  /// True for a photo the API serves; false for a file kept on this phone.
  static bool isRemote(String path) =>
      DiscountTransaction.isServerImagePath(path);

  @override
  ConsumerState<ReceiptPhoto> createState() => _ReceiptPhotoState();
}

class _ReceiptPhotoState extends ConsumerState<ReceiptPhoto> {
  Future<String?>? _token;
  int _attempt = 0;

  bool get _remote => ReceiptPhoto.isRemote(widget.path);

  @override
  void initState() {
    super.initState();
    if (_remote) _token = ref.read(localStorageProvider).readSessionToken();
  }

  /// Loading until the first frame is decoded, then the photo.
  Widget _photoOrLoading(
    BuildContext context,
    Widget photo,
    int? frame,
    bool wasSynchronouslyLoaded,
  ) => frame == null && !wasSynchronouslyLoaded
      ? _Loading(label: context.l10n.receiptPhotoLoading)
      : widget.loadedBuilder?.call(photo) ?? photo;

  void _retry(String url) {
    NetworkImage(url).evict();
    setState(() {
      _attempt++;
      _token = ref.read(localStorageProvider).readSessionToken();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final path = widget.path;
    if (!_remote) {
      final file = File(path);
      if (!file.existsSync()) {
        return _Notice(text: l10n.receiptPhotoMissing);
      }
      return Image.file(
        file,
        fit: BoxFit.contain,
        semanticLabel: l10n.previewPhotoSemantics,
        frameBuilder: _photoOrLoading,
        errorBuilder: (_, _, _) => _Notice(text: l10n.receiptPhotoError),
      );
    }

    final url = ref.read(apiClientProvider).resolve(path);
    return FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _Loading(label: l10n.receiptPhotoLoading);
        }
        final token = snapshot.data;
        return Image.network(
          url,
          key: ValueKey(_attempt),
          fit: BoxFit.contain,
          semanticLabel: l10n.previewPhotoSemantics,
          headers: token == null ? null : {'Authorization': 'Bearer $token'},
          frameBuilder: _photoOrLoading,
          errorBuilder: (_, _, _) => _Notice(
            text: l10n.receiptPhotoError,
            action: OutlinedAppButton(
              label: l10n.tryAgain,
              icon: Icons.refresh,
              onPressed: () => _retry(url),
            ),
          ),
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      liveRegion: true,
      child: const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final content = Padding(
      // At large text the button needs the width.
      padding: useStackedRows(context)
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 24)
          : const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: 48,
            color: palette.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: palette.text),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
    // The photo box has a fixed height, so a long notice scrolls inside it.
    return CenteredMessage(child: content);
  }
}
