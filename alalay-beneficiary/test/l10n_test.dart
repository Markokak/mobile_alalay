import 'dart:convert';
import 'dart:io';

import 'package:alalay_beneficiary/core/network/api_exception.dart';
import 'package:alalay_beneficiary/features/establishments/domain/business_type.dart';
import 'package:alalay_beneficiary/features/profile/domain/card_type.dart';
import 'package:alalay_beneficiary/features/profile/domain/cardholder_profile.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String name) =>
    jsonDecode(File('lib/l10n/$name').readAsStringSync())
        as Map<String, dynamic>;

/// `{name}` placeholders and `{name, plural, ...}` arguments in an ICU
/// message, leaving out the text of plural choices such as `=0{...}`.
Set<String> _placeholders(String message) =>
    RegExp(r'(?<![\w=])\{(\w+)[},]')
        .allMatches(message)
        .map((m) => m.group(1)!)
        .toSet();

void main() {
  group('language files', () {
    final en = _arb('app_en.arb');
    final fil = _arb('app_fil.arb');
    final keys = en.keys.where((k) => !k.startsWith('@')).toList();

    test('Filipino has every English message and no others', () {
      expect(keys.where((k) => !fil.containsKey(k)), isEmpty);
      expect(
        fil.keys.where((k) => !k.startsWith('@') && !en.containsKey(k)),
        isEmpty,
      );
    });

    test('both languages use the same placeholders', () {
      for (final key in keys) {
        expect(
          _placeholders(fil[key] as String),
          _placeholders(en[key] as String),
          reason: key,
        );
      }
    });

    test('the Filipino file is marked for a fluent speaker to check', () {
      expect(fil['@@x-review'], isA<String>());
      expect(fil['@@locale'], 'fil');
    });
  });

  group('labels for API values', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final fil = lookupAppLocalizations(const Locale('fil'));

    test('every value has words in both languages', () {
      for (final l in [en, fil]) {
        for (final t in CardType.values) {
          expect(l.cardType(t), isNotEmpty);
          expect(l.office(t), isNotEmpty);
        }
        for (final t in DiscountType.values) {
          expect(l.discountType(t), isNotEmpty);
          expect(l.discountTypeLong(t), isNotEmpty);
        }
        for (final t in BusinessType.values) {
          expect(l.businessType(t), isNotEmpty);
        }
        for (final s in CardState.values) {
          expect(l.cardState(s), isNotEmpty);
        }
        for (final s in ReceiptStatus.values) {
          expect(l.receiptStatus(s), isNotEmpty);
        }
      }
    });

    test('senior citizen cards go to OSCA, PWD cards to PDAO', () {
      expect(en.office(CardType.sc), 'OSCA');
      expect(en.office(CardType.pwd), 'PDAO');
      expect(fil.office(CardType.sc), 'OSCA');
      expect(fil.office(CardType.pwd), 'PDAO');
    });

    test('the discount label follows the saved type', () {
      expect(en.discountType(DiscountType.twenty), '20%');
      expect(en.discountType(DiscountType.five), '5% BNPC');
      expect(en.discountType(DiscountType.five), isNot(contains('20')));
    });

    test('an unknown item category is shown as sent', () {
      expect(en.category('medicine'), 'Medicine');
      expect(en.category('newCategory'), 'newCategory');
    });

    test('an unknown announcement source shows no label', () {
      expect(en.announcementSource('osca'), 'OSCA');
      expect(en.announcementSource(null), isNull);
      expect(en.announcementSource('other'), isNull);
    });

    test('errors use our words, never the server message', () {
      const network = ApiException(ApiErrorType.network);
      expect(en.apiError(network), en.errorNetwork);
      const server = ApiException(
        ApiErrorType.server,
        message: 'MongoServerError: something internal',
      );
      expect(en.apiError(server), en.errorServer);
      expect(en.apiError(server), isNot(contains('Mongo')));
      const expired = ApiException(
        ApiErrorType.unauthorized,
        code: 'TOKEN_EXPIRED',
      );
      expect(en.apiError(expired), en.errorSessionEnded);
      const wrongPin = ApiException(
        ApiErrorType.unauthorized,
        code: 'PIN_INVALID',
      );
      expect(en.apiError(wrongPin), en.errorInvalid);
      expect(en.apiError(StateError('x')), en.errorGeneric);
    });

    test('Filipino counts always show the number', () {
      // The Filipino plural rule treats many numbers as "one", so the
      // messages print the number in that case too.
      for (final n in [1, 2, 3, 5, 11, 21]) {
        expect(fil.historyShowing(n), contains('$n'), reason: 'n=$n');
        expect(fil.storesCount(n), contains('$n'), reason: 'n=$n');
        expect(fil.homeFromPurchases(n), contains('$n'), reason: 'n=$n');
        expect(fil.unlockWrong(n), contains('$n'), reason: 'n=$n');
        expect(fil.unlockLocked(n), contains('$n'), reason: 'n=$n');
      }
    });
  });
}
