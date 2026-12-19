// AOS26: steps many widget tests share.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> logIn(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const Key('login-email')), email);
  await tester.enterText(find.byKey(const Key('login-password')), password);
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

/// Logs in as the first fake academy (Sri Abacus).
Future<void> logInAsSri(WidgetTester tester) => logIn(tester, 'sri@abacus.test', 'right password');
