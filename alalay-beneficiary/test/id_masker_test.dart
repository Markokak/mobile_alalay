import 'package:alalay_beneficiary/core/utils/id_masker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('masks like the backend: prefix, separators and last 3 kept', () {
    expect(IdMasker.mask('SC-DEMO-0187-2041'), 'SC-****-****-*041');
    expect(IdMasker.mask('pwd-demo-1201-3344'), 'PWD-****-****-*344');
  });

  test('short values are never shown whole', () {
    expect(IdMasker.mask('AB'), '*B');
    expect(IdMasker.mask(''), '—');
    expect(IdMasker.mask(null), '—');
  });

  test('ensureMasked keeps masked values and masks the rest', () {
    expect(IdMasker.ensureMasked('SC-****-****-*041'), 'SC-****-****-*041');
    expect(IdMasker.ensureMasked('SC-DEMO-0187-2041'), 'SC-****-****-*041');
    expect(IdMasker.ensureMasked(null), '—');
  });
}
