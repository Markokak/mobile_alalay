import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/status_banner.dart';

/// Privacy notice accepted at activation and reachable from Account.
class PrivacyNoticeScreen extends StatelessWidget {
  const PrivacyNoticeScreen({super.key});

  static const _sections = <(String, String)>[
    (
      'Who runs ALALAY',
      'ALALAY is a capstone project of students of National University, '
          'Quezon City. This version is a proof of concept that uses sample '
          'data only.',
    ),
    (
      'What ALALAY keeps about you',
      '• Your card ID number, your name as printed on the card, your card type '
          'and whether the card is active.\n'
          '• Your barangay. ALALAY never keeps your full address.\n'
          '• Your birthdate, used only to confirm that the card is yours when '
          'you activate it. It is never shown or sent back to any app.\n'
          '• Your password, stored only in a form that cannot be read back.\n'
          '• The discounts recorded when you show your card at a participating '
          'store: store, branch, date, amounts, discount type and reference '
          'number.',
    ),
    (
      'What ALALAY does not collect',
      'Your location, contacts, photos or files. There is no advertising or '
          'analytics tracking in this app. Card checks that fail are not '
          'recorded.',
    ),
    (
      'Why',
      'To show your digital card and its QR code, your weekly BNPC discount '
          'balance and your discount history, and to show announcements from '
          'the city, OSCA and PDAO for your card type and barangay.',
    ),
    (
      'Who can see it',
      'You. A participating store sees your name, barangay and card status '
          'only when the cashier checks your card. Authorized OSCA and PDAO '
          'staff can review records through the ALALAY web portal.',
    ),
    (
      'On this phone',
      'Your sign-in session and the text of your QR code are kept in the '
          "phone's secure storage. A copy of your card details (with the ID "
          'number masked) and your recent history is kept so you can view '
          'them offline. All of it is removed when you sign out.',
    ),
    (
      'Your rights',
      'Under the Data Privacy Act of 2012 (RA 10173) you may ask to see, '
          'correct or delete your information. Contact OSCA (senior citizens) '
          'or PDAO (persons with disability).',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Privacy notice',
      onBack: () => context.pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBanner(
            tone: BannerTone.info,
            title: 'Proof of concept',
            message:
                'Use sample data only. Do not enter real personal '
                'information.',
          ),
          const SizedBox(height: 16),
          for (final (heading, text) in _sections) ...[
            Semantics(
              header: true,
              child: Text(heading, style: AppTextStyles.subtitle),
            ),
            const SizedBox(height: 6),
            Text(text, style: AppTextStyles.body),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}
