// AOS26: ScreenLoader<T> owns a screen's loaded value, optional repository
// listening, and a queued reload so repo changes arriving during a load are
// never dropped. Extends Command<void> so screens keep running/error states,
// Retry, and CommandApiError unchanged.

import 'package:flutter/foundation.dart';

import 'command.dart';
import 'result.dart';

class ScreenLoader<T> extends Command<void> {
  ScreenLoader(
    this._fetch, {
    this._reloadOn,
    this._shouldReload,
    this.onValue,
    bool autoLoad = true,
  }) {
    _reloadOn?.addListener(_onReload);
    if (autoLoad) execute();
  }

  final Future<Result<T>> Function() _fetch;
  final Listenable? _reloadOn;
  final bool Function()? _shouldReload;
  final void Function(T value)? onValue;

  T? _value;
  bool _reloadQueued = false;
  bool _disposed = false;
  Future<void>? _inFlight;

  /// Latest loaded value, or null before the first successful load.
  T? get value => _value;

  /// True after at least one load has succeeded.
  bool get loaded => _value != null;

  /// Starts a load, or queues one more load if one is already running so
  /// changes arriving mid-flight are not lost.
  Future<void> execute() {
    if (_disposed) return Future.value();
    if (running) {
      _reloadQueued = true;
      return _inFlight ?? Future.value();
    }
    final future = runAction(_runLoop);
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) _inFlight = null;
    });
    return future;
  }

  void _onReload() {
    if (_disposed) return;
    if (_shouldReload != null && !_shouldReload()) return;
    execute();
  }

  Future<Result<void>> _runLoop() async {
    while (true) {
      _reloadQueued = false;
      final result = await _fetch();
      if (_disposed) return const Result.ok(null);
      if (_reloadQueued) continue;
      if (result case Ok(:final value)) {
        _value = value;
        onValue?.call(value);
      }
      return switch (result) {
        Ok() => const Result.ok(null),
        Failure(:final error) => Result.failure(error),
      };
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _reloadOn?.removeListener(_onReload);
    super.dispose();
  }
}
