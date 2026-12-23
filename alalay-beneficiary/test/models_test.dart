import 'package:alalay_beneficiary/core/network/page_result.dart';
import 'package:alalay_beneficiary/features/announcements/domain/announcement.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/auth/domain/card_qr_code.dart';
import 'package:alalay_beneficiary/features/establishments/domain/business_type.dart';
import 'package:alalay_beneficiary/features/establishments/domain/participating_establishment.dart';
import 'package:alalay_beneficiary/features/profile/domain/bnpc_week.dart';
import 'package:alalay_beneficiary/features/profile/domain/card_type.dart';
import 'package:alalay_beneficiary/features/profile/domain/cardholder_profile.dart';
import 'package:alalay_beneficiary/features/settings/domain/app_settings.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:alalay_beneficiary/features/transactions/domain/savings_summary.dart';
import 'package:alalay_beneficiary/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));

  group('activation', () {
    test('reads the answer', () {
      final answer = ActivationResponse.fromJson(activationJson());
      expect(answer.token, 'header.payload.signature');
      expect(answer.cardholder.cardType, CardType.sc);
    });

    test('an answer without a token is rejected', () {
      expect(
        () => ActivationResponse.fromJson({...activationJson(), 'token': ''}),
        throwsFormatException,
      );
    });

    test('the PIN is due 7 days after it was accepted, also after a '
        'restart', () {
      final before = DateTime.now();
      final session = AuthSession.pinAccepted();
      final after = DateTime.now();
      const week = Duration(days: 7);
      for (final s in [session, AuthSession.fromJson(session.toJson())]) {
        expect(s.pinDue(), isFalse);
        expect(
          s.pinDue(before.add(week).subtract(const Duration(minutes: 1))),
          isFalse,
        );
        expect(s.pinDue(after.add(week)), isTrue);
      }
    });

    test('the ID number is taken from the QR code, alone or inside a text', () {
      for (final text in [
        'SC-DEMO-0187-2041',
        ' sc-demo-0187-2041\n',
        'https://alalay.example/card/SC-DEMO-0187-2041?v=1',
        '{"id":"SC-DEMO-0187-2041"}',
      ]) {
        expect(idNumberFromQrCode(text), 'SC-DEMO-0187-2041', reason: text);
      }
      expect(idNumberFromQrCode('PWD-DEMO-2210-5566'), 'PWD-DEMO-2210-5566');
      for (final text in ['', 'https://example.com', 'SC-DEMO-0187']) {
        expect(idNumberFromQrCode(text), isNull, reason: text);
      }
    });
  });

  group('CardholderProfile', () {
    test('reads the profile view', () {
      final p = CardholderProfile.fromJson(profileJson());
      expect(p.idNumberMasked, 'SC-****-****-*041');
      expect(p.status, CardStatus.active);
      expect(p.claimedAt, DateTime.utc(2026, 12, 1, 3));
      expect(p.bnpcWeek?.capCentavos, 12500);
      expect(p.initials, 'RC', reason: 'the SAMPLE marker is skipped');
    });

    test('PWD card type', () {
      final p = CardholderProfile.fromJson(profileJson(cardType: 'pwd'));
      expect(p.cardType, CardType.pwd);
      expect(en.cardType(p.cardType), 'PWD');
      expect(en.office(p.cardType), 'PDAO');
    });

    test('an unmasked ID from the server is masked before display', () {
      final p = CardholderProfile.fromJson({
        ...profileJson(),
        'idNumberMasked': 'SC-DEMO-0187-2041',
      });
      expect(p.idNumberMasked, 'SC-****-****-*041');
    });

    test('unknown card type is an error, not a guess', () {
      expect(
        () => CardholderProfile.fromJson({...profileJson(), 'cardType': 'x'}),
        throwsFormatException,
      );
    });

    test('round-trips through the cache format', () {
      final p = CardholderProfile.fromJson(profileJson());
      final again = CardholderProfile.fromJson(p.toJson());
      expect(again.displayName, p.displayName);
      expect(again.bnpcWeek?.usedCentavos, p.bnpcWeek?.usedCentavos);
    });
  });

  group('BnpcWeek', () {
    test('fields and progress', () {
      final w = BnpcWeek.fromJson(bnpcWeekJson(used: 5000));
      expect(w.weekStart, DateTime.utc(2026, 12, 20, 16));
      expect(w.remainingCentavos, 7500);
      expect(w.usedFraction, closeTo(0.4, 1e-9));
      expect(w.isCapReached, isFalse);
    });

    test('at or past the cap', () {
      final w = BnpcWeek.fromJson({
        ...bnpcWeekJson(used: 13000),
        'remainingCentavos': 0,
      });
      expect(w.usedFraction, 1.0);
      expect(w.isCapReached, isTrue);
    });

    test('a zero cap does not divide by zero', () {
      final w = BnpcWeek.fromJson(bnpcWeekJson(used: 0, cap: 0));
      expect(w.usedFraction, 0);
    });
  });

  group('BeneficiaryTransaction', () {
    test('reads the beneficiary view', () {
      final t = BeneficiaryTransaction.fromJson(transactionJson());
      expect(t.reference, 'ALY-26-0000042');
      expect(t.establishment?.name, 'Botika Demo');
      expect(t.establishment?.businessType, BusinessType.pharmacy);
      expect(en.businessType(t.establishment!.businessType), 'Pharmacy');
      expect(t.discountType, DiscountType.twenty);
      expect(t.receiptStatus, ReceiptStatus.ok);
    });

    test('missing establishment', () {
      final t = BeneficiaryTransaction.fromJson({
        ...transactionJson(),
        'establishment': null,
        'receiptStatus': 'needsReview',
        'discountType': 'mixed',
      });
      expect(t.establishment, isNull);
      expect(t.receiptStatus, ReceiptStatus.needsReview);
      expect(t.discountType, DiscountType.mixed);
    });

    test('amounts that are not known stay empty, never 0', () {
      final t = BeneficiaryTransaction.fromJson(unconfirmedJson());
      expect(t.underReview, isTrue);
      expect(t.totalCentavos, isNull);
      expect(t.discountCentavos, isNull);
      expect(t.discountType, isNull);
      expect(en.amount(t.discountCentavos), 'Not yet confirmed');
      expect(en.itemsOf(t), 'Not yet confirmed');

      // The copy kept for reading without a connection.
      final again = BeneficiaryTransaction.fromJson(t.toJson());
      expect(again.discountCentavos, isNull);
      expect(again.discountType, isNull);
    });

    test('a checked receipt without items says so', () {
      final t = BeneficiaryTransaction.fromJson({
        ...transactionJson(),
        'itemCategories': <String>[],
      });
      expect(en.itemsOf(t), 'No item types recorded');
    });
  });

  test('Announcement', () {
    final a = Announcement.fromJson(announcementJson());
    expect(en.announcementSource(a.source), 'OSCA');
    expect(a.barangay, isNull);
    expect(Announcement.fromJson(a.toJson()).title, a.title);
  });

  test('PageResult.hasMore', () {
    final page = PageResult.fromJson({
      'items': [transactionJson()],
      'page': 1,
      'limit': 1,
      'total': 3,
    }, BeneficiaryTransaction.fromJson);
    expect(page.items, hasLength(1));
    expect(page.hasMore, isTrue);
  });

  group('card expiry and state', () {
    CardholderProfile card({
      String status = 'active',
      String? expiryDate,
      bool expired = false,
    }) => CardholderProfile.fromJson(
      profileJson(status: status, expiryDate: expiryDate, expired: expired),
    );

    test('no expiry date means the card does not expire', () {
      final p = card();
      expect(p.expiryDate, isNull);
      expect(p.isExpired(DateTime.utc(2099)), isFalse);
      expect(p.state(DateTime.utc(2099)), CardState.valid);
    });

    test('valid through the end of the expiry date in Manila', () {
      final p = card(expiryDate: '2026-12-31');
      expect(p.expiryDate, DateTime.utc(2026, 12, 31));
      // 31 Dec 23:59 Manila = 31 Dec 15:59 UTC.
      expect(p.state(DateTime.utc(2026, 12, 31, 15, 59)), CardState.valid);
      // 1 Jan 00:00 Manila = 31 Dec 16:00 UTC.
      expect(p.state(DateTime.utc(2026, 12, 31, 16)), CardState.expired);
    });

    test('the server flag wins', () {
      final p = card(expiryDate: '2099-01-01', expired: true);
      expect(p.state(DateTime.utc(2026, 1, 1)), CardState.expired);
    });

    test('revoked and inactive come before expired', () {
      final now = DateTime.utc(2026, 1, 1);
      final inactive = card(status: 'inactive', expiryDate: '2020-01-01');
      expect(inactive.state(now), CardState.inactive);
      final revoked = card(status: 'revoked', expiryDate: '2020-01-01');
      expect(revoked.state(now), CardState.revoked);
      expect(
        CardholderProfile.fromJson(revoked.toJson()).state(now),
        CardState.revoked,
        reason: 'the copy kept for reading without a connection',
      );
    });

    test('a status this version does not know is never valid', () {
      expect(card(status: 'other').state(), CardState.inactive);
    });

    test('expiry survives the offline cache', () {
      final p = card(expiryDate: '2030-06-15', expired: false);
      final again = CardholderProfile.fromJson(p.toJson());
      expect(again.expiryDate, DateTime.utc(2030, 6, 15));
      expect(again.expiredOnServer, isFalse);
    });

    test('a malformed date is treated as missing, not guessed', () {
      expect(card(expiryDate: '31/12/2030').expiryDate, isNull);
    });
  });

  group('SavingsSummary', () {
    test('reads totals and per-type totals', () {
      final s = SavingsSummary.fromJson(savingsSummaryJson());
      expect(s.totalDiscountCentavos, 30010);
      expect(s.transactionCount, 2);
      expect(s.forType(DiscountType.twenty).discountCentavos, 25010);
      expect(s.forType(DiscountType.five).transactionCount, 1);
      expect(s.totalFor(null).discountCentavos, 30010);
      expect(s.totalFor(DiscountType.mixed).discountCentavos, 0);
    });

    test('a missing type reads as zero', () {
      final s = SavingsSummary.fromJson({
        'totalDiscountCentavos': 100,
        'transactionCount': 1,
        'byDiscountType': {
          'twenty': {'discountCentavos': 100, 'transactionCount': 1},
        },
      });
      expect(s.forType(DiscountType.five).discountCentavos, 0);
      expect(s.withoutAmountCount, 0, reason: 'a copy saved by an older app');
      expect(SavingsSummary.fromJson(s.toJson()).totalDiscountCentavos, 100);
    });

    test('counts the receipts that are not in the totals', () {
      final s = SavingsSummary.fromJson(
        savingsSummaryJson(withoutAmountCount: 3),
      );
      expect(s.withoutAmountCount, 3);
      expect(s.transactionCount, 2);
      expect(SavingsSummary.fromJson(s.toJson()).withoutAmountCount, 3);
    });
  });

  group('stores', () {
    test('ParticipatingEstablishment reads name, branch and type', () {
      final e = ParticipatingEstablishment.fromJson(establishmentJson());
      expect(e.name, 'Botika Demo');
      expect(e.branch, 'Commonwealth');
      expect(e.businessType, BusinessType.pharmacy);
      expect(e.key, 'Botika Demo\u0000Commonwealth');
    });

    test('an unknown store type reads as other', () {
      expect(BusinessType.fromJson('bakery'), BusinessType.other);
      expect(BusinessType.fromJson(null), BusinessType.other);
    });
  });

  group('settings', () {
    test('language for a first start follows the phone', () {
      expect(AppLanguage.forDevice(const Locale('fil')), AppLanguage.filipino);
      expect(AppLanguage.forDevice(const Locale('tl')), AppLanguage.filipino);
      expect(
        AppLanguage.forDevice(const Locale('en', 'PH')),
        AppLanguage.english,
      );
      expect(AppLanguage.forDevice(null), AppLanguage.english);
    });

    test('unknown saved values fall back to the defaults', () {
      expect(AppLanguage.fromCode('xx'), isNull);
      expect(TextSizeOption.fromName('huge'), TextSizeOption.standard);
      expect(TextSizeOption.largest.factor, greaterThan(1));
    });
  });
}
