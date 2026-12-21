import 'package:capstone_alalay/core/utils/id_masker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IdMasker.mask', () {
    test('keeps prefix, separators and the last 3 digits', () {
      expect(IdMasker.mask('SC-QC01-0187-2041'), 'SC-****-****-*041');
    });

    test('works for PWD cards', () {
      expect(IdMasker.mask('PWD-AB12-0001-9999'), 'PWD-****-****-*999');
    });

    test('normalises case and whitespace', () {
      expect(IdMasker.mask('  sc-qc01-0187-2041 '), 'SC-****-****-*041');
    });

    test('masks values without a known prefix', () {
      expect(IdMasker.mask('ABC12345'), '*****345');
    });

    test('never reveals a very short value whole', () {
      expect(IdMasker.mask('AB'), '*B');
      expect(IdMasker.mask('7'), '*');
    });

    test('shows a dash for missing values', () {
      expect(IdMasker.mask(null), '—');
      expect(IdMasker.mask('   '), '—');
    });

    test('exactly 3 characters stay visible after the prefix', () {
      final masked = IdMasker.mask('SC-ZZ99-1234-5678');
      final visible = masked.substring(2).replaceAll(RegExp(r'[-*]'), '');
      expect(visible.length, 3);
      expect(masked.contains('1234'), isFalse);
    });
  });
}
