import 'package:capstone_alalay/core/config/app_config.dart';
import 'package:capstone_alalay/features/verify/presentation/verify_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig.idNumberRegExp', () {
    const valid = [
      'SC-QC01-0187-2041',
      'PWD-AB12-0001-9999',
      'SC-ZZZZ-0000-0000',
    ];
    const invalid = [
      '',
      'sc-qc01-0187-2041', // lower case: the entry field upper-cases first
      'SC-QC1-0187-2041',
      'SC-QC01-187-2041',
      'SC-QC01-0187-20412',
      'XX-QC01-0187-2041',
      'SCQC0101872041',
      'SC QC01 0187 2041',
      'SC-QC01-0187-2041 ',
    ];

    for (final id in valid) {
      test('accepts $id', () {
        expect(AppConfig.idNumberRegExp.hasMatch(id), isTrue);
      });
    }
    for (final id in invalid) {
      test('rejects "$id"', () {
        expect(AppConfig.idNumberRegExp.hasMatch(id), isFalse);
      });
    }
  });

  group('QR payload parsing', () {
    test('trims a plain payload', () {
      expect(
        defaultQrPayloadParser('  SC-QC01-0187-2041 \n'),
        'SC-QC01-0187-2041',
      );
    });

    test('extracts the ID from a URL', () {
      expect(
        defaultQrPayloadParser(
          'https://alalay.example/card?id=SC-QC01-0187-2041',
        ),
        'SC-QC01-0187-2041',
      );
    });

    test('extracts the ID from JSON, upper-cased', () {
      expect(
        defaultQrPayloadParser('{"id":"pwd-ab12-0001-9999"}'),
        'PWD-AB12-0001-9999',
      );
    });

    test('returns null for an empty payload', () {
      expect(defaultQrPayloadParser('   '), isNull);
    });

    test('idFromQrPayload rejects payloads that are not an ID', () {
      expect(idFromQrPayload('hello world'), isNull);
      expect(idFromQrPayload('SC-QC01-0187-2041'), 'SC-QC01-0187-2041');
    });
  });
}
