import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/outlined_app_button.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/discount_transaction.dart';

/// The receipt photo of a record: the copy kept on this phone when there
/// is one, otherwise the photo from the API (`receiptImageUrl`), loaded
/// with the session token.
class ReceiptPhoto extends ConsumerStatefulWidget {
  const ReceiptPhoto({super.key, required this.path});

  /// A file path on this phone or the API path of the photo.
  final String path;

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
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : _Loading(label: l10n.receiptPhotoLoading),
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
      padding: const EdgeInsets.all(24),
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
    // The photo box has a fixed height; with large text the notice scrolls
    // inside it instead of being cut off.
    return LayoutBuilder(
      builder: (context, constraints) => constraints.hasBoundedHeight
          ? SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(child: content),
              ),
            )
          : content,
    );
  }
}
