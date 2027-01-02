// AOS26: the Command pattern keeps the running state and the last result.

import 'dart:async';

import 'package:aos_academy_app/utils/command.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('runs, keeps the result and ignores a second run while busy', () async {
    final gate = Completer<void>();
    var runs = 0;
    final command = Command0<int>(() async {
      runs += 1;
      await gate.future;
      return const Result.ok(7);
    });

    final first = command.execute();
    expect(command.running, isTrue);
    unawaited(command.execute()); // ignored: already running
    gate.complete();
    await first;

    expect(runs, 1);
    expect(command.running, isFalse);
    expect(command.completed, isTrue);
    expect((command.result! as Ok<int>).value, 7);
  });

  test('an action that throws is a failure, not silence', () async {
    final command = Command0<void>(() async => throw Exception('storage failed'));
    await command.execute();
    expect(command.failed, isTrue);
    expect(command.running, isFalse);
  });

  test('a crash is a failure, and is still reported for developers', () async {
    final reported = <Object>[];
    final before = FlutterError.onError;
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    final crash = RangeError('a bug');

    final command = Command0<void>(() async => throw crash);
    await command.execute();

    expect(command.failed, isTrue);
    expect(command.running, isFalse);
    expect(reported, [same(crash)]);
  });

  test('an action may end after its screen has closed', () async {
    final gate = Completer<Result<int>>();
    final command = Command0<int>(() => gate.future);
    final run = command.execute();
    command.dispose();
    gate.complete(const Result.ok(1));
    await expectLater(run, completes);
  });

  test('a failure is kept as the error until cleared', () async {
    final command = Command1<void, String>((name) async => Result.failure(Exception('no $name')));
    await command.execute('login');
    expect(command.failed, isTrue);
    expect(command.error.toString(), contains('no login'));
    command.clearResult();
    expect(command.result, isNull);
  });
}
