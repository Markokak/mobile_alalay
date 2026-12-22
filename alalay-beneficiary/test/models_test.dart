import 'package:alalay_beneficiary/core/network/page_result.dart';
import 'package:alalay_beneficiary/features/announcements/domain/announcement.dart';
import 'package:alalay_beneficiary/features/auth/domain/beneficiary_session.dart';
import 'package:alalay_beneficiary/features/profile/domain/bnpc_week.dart';
import 'package:alalay_beneficiary/features/profile/domain/card_type.dart';
import 'package:alalay_beneficiary/features/profile/domain/cardholder_profile.dart';
import 'package:alalay_beneficiary/features/transactions/domain/beneficiary_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  group('LoginResponse / AuthSession', () {
    test('reads the claim and login answer', () {
      final login = LoginResponse.fromJson(loginJson());
      expect(login.token, 'header.payload.signature');
      expect(login.user.role, 'cardholder');
      expect(login.cardholder.cardType, CardType.sc);
      expect(AuthSession.fromLogin(login).provisional, isFalse);
    });

    test('bypass mode marks the session provisional', () {
      final login = LoginResponse.fromJson(loginJson(authMode: 'bypass'));
      expect(AuthSession.fromLogin(login).provisional, isTrue);
    });

    test('a missing token is rejected', () {
      expect(
        () => LoginResponse.fromJson({...loginJson(), 'token': ''}),
        throwsFormatException,
      );
    });

    test('expiry', () {
      final s = AuthSession.fromLogin(
        LoginResponse.fromJson(
          loginJson(expiresAt: '2026-12-21T12:00:00.000Z'),
        ),
      );
      expect(s.isExpired(DateTime.utc(2026, 12, 21, 11, 59)), isFalse);
      expect(s.isExpired(DateTime.utc(2026, 12, 21, 12)), isTrue);
      final again = AuthSession.fromJson(s.toJson());
      expect(again.expiresAt, s.expiresAt);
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
      expect(p.cardType.shortLabel, 'PWD');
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
      expect(t.establishment?.businessTypeLabel, 'Pharmacy');
      expect(t.discountType, DiscountType.twenty);
      expect(t.paidCentavos, 100040);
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
  });

  test('Announcement', () {
    final a = Announcement.fromJson(announcementJson());
    expect(a.sourceLabel, 'OSCA');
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
}
