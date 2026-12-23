import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets(
    'accepts arbitrary non-empty demo credentials without login API',
    (tester) async {
      final container = await pumpApp(
        tester,
        signedIn: false,
        demoMode: true,
        useDemoApi: true,
      );

      expect(find.text('DEMO MODE · Sample data only'), findsOneWidget);
      expect(find.text('Activate my account'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'anything-at-all',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'not-a-real-pass',
      );
      await tapOn(tester, find.text('Sign in'));

      expect(locationOf(container), '/home');
      expect(find.text('SAMPLE Rosa Dela Cruz'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
