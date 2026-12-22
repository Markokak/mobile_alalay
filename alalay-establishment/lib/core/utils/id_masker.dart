import '../config/app_config.dart';

/// Masks cardholder ID numbers for display and logs.
///
/// Keeps the card prefix (`SC` / `PWD`), the separators and the last
/// [AppConfig.maskVisibleDigits] characters; everything else becomes `*`.
/// `SC-XXXX-0000-1234` → `SC-****-****-*234`.
abstract final class IdMasker {
  static final RegExp _prefix = RegExp(r'^(SC|PWD)(?=[-\s])');
  static final RegExp _separator = RegExp(r'[-\s]');

  static String mask(
    String? idNumber, {
    int visible = AppConfig.maskVisibleDigits,
  }) {
    if (idNumber == null) return '—';
    final id = idNumber.trim().toUpperCase();
    if (id.isEmpty) return '—';

    final prefixMatch = _prefix.firstMatch(id);
    final prefixLength = prefixMatch?.end ?? 0;

    // Indices of characters that may be revealed: non-separators after the
    // prefix, counted from the end.
    final candidates = <int>[];
    for (var i = id.length - 1; i >= prefixLength; i--) {
      if (!_separator.hasMatch(id[i])) candidates.add(i);
    }
    final revealCount = candidates.length <= visible
        // Very short values: reveal fewer so the value is never shown whole.
        ? (candidates.length - 1).clamp(0, visible)
        : visible;
    final revealed = candidates.take(revealCount).toSet();

    final out = StringBuffer();
    for (var i = 0; i < id.length; i++) {
      final ch = id[i];
      if (i < prefixLength || _separator.hasMatch(ch) || revealed.contains(i)) {
        out.write(ch);
      } else {
        out.write('*');
      }
    }
    return out.toString();
  }

  /// The characters left visible at the end of a masked number, so a screen
  /// reader can say "ends in 234" instead of reading every star.
  static String visibleTail(String masked) {
    final i = masked.lastIndexOf('*');
    return i < 0 ? masked : masked.substring(i + 1);
  }
}
