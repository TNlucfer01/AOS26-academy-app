// AOS26: unit tests for ScreenLoader<T> covering queued reloads during an
// in-flight load, shouldReload gating, errors, and safe disposal.

import 'dart:async';

import 'package:aos_academy_app/utils/result.dart';
import 'package:aos_academy_app/utils/screen_loader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _Signal extends ChangeNotifier {
  void fire() => notifyListeners();
}

void main() {
  test('queues a reload arriving while a load is running and keeps only the latest value', () async {
    final repo = _Signal();
    final completers = <Completer<Result<int>>>[];
    final values = <int>[];

    final loader = ScreenLoader<int>(
      () {
        final c = Completer<Result<int>>();
        completers.add(c);
        return c.future;
      },
      reloadOn: repo,
      onValue: values.add,
    );
    addTearDown(() {
      loader.dispose();
      repo.dispose();
    });

    expect(loader.running, isTrue);
    expect(completers.length, 1);

    // Repo mutates while the first load is still in flight.
    repo.fire();
    expect(completers.length, 1, reason: 'must wait for in-flight load before starting the queued one');

    completers[0].complete(const Result.ok(1));
    await Future<void>.delayed(Duration.zero);

    expect(completers.length, 2, reason: 'queued reload must run immediately after the first finishes');
    expect(loader.value, isNull, reason: 'stale first result must not be committed');

    completers[1].complete(const Result.ok(2));
    await Future<void>.delayed(Duration.zero);

    expect(loader.running, isFalse);
    expect(loader.loaded, isTrue);
    expect(loader.value, 2);
    expect(values, [2]);
  });

  test('respects shouldReload and records failures', () async {
    final repo = _Signal();
    var allow = false;
    var calls = 0;

    final loader = ScreenLoader<String>(
      () async {
        calls += 1;
        return Result.failure(Exception('boom'));
      },
      reloadOn: repo,
      shouldReload: () => allow,
      autoLoad: false,
    );
    addTearDown(() {
      loader.dispose();
      repo.dispose();
    });

    repo.fire();
    expect(calls, 0);

    allow = true;
    repo.fire();
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);
    expect(loader.failed, isTrue);
    expect(loader.loaded, isFalse);
    expect(loader.error.toString(), contains('boom'));
  });

  test('disposing during an in-flight load ignores completion and stops listening', () async {
    final repo = _Signal();
    final c = Completer<Result<int>>();
    var notifications = 0;

    final loader = ScreenLoader<int>(() => c.future, reloadOn: repo);
    loader.addListener(() => notifications += 1);

    loader.dispose();
    c.complete(const Result.ok(99));
    await Future<void>.delayed(Duration.zero);
    repo.fire();

    expect(notifications, 0);
    expect(loader.value, isNull);
    repo.dispose();
  });
}
