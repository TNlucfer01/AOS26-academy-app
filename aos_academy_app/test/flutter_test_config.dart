// AOS26: flutter test runs this before every test file in test/.
// A tap that misses its widget (off screen or covered) fails right away, at
// the tap line, instead of only warning and failing a few lines later.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
