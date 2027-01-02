// AOS26: Command objects for view models (Flutter app architecture guide,
// "Command" pattern).
//
// A command wraps one action a screen can start (log in, retry, log out). It
// knows whether it is running and keeps the last Result, so the screen can
// show a spinner or an error without its own bool flags, and a second tap
// while it runs does nothing.

import 'package:flutter/foundation.dart';

import 'result.dart';

/// Fallback message shown when a command fails with an unexpected error.
const defaultErrorMessage = 'Something went wrong. Please try again.';

/// What a command says when the server can't be reached at all. Screens show
/// the offline look for it instead of a server error (#131).
const offlineErrorMessage = "Can't reach Abacus Online. Check your internet and try again.";

typedef CommandAction0<T> = Future<Result<T>> Function();
typedef CommandAction1<T, A> = Future<Result<T>> Function(A argument);

abstract class Command<T> extends ChangeNotifier {
  bool _running = false;
  Result<T>? _result;

  /// True while the action runs.
  bool get running => _running;

  /// The last result, or null before the first run or after [clearResult].
  Result<T>? get result => _result;

  /// The last run failed.
  bool get failed => _result is Failure<T>;

  /// The last run worked.
  bool get completed => _result is Ok<T>;

  /// The exception of the last failed run, or null.
  Exception? get error => switch (_result) {
        Failure<T>(:final error) => error,
        _ => null,
      };

  void clearResult() {
    _result = null;
    notifyListeners();
  }

  bool _disposed = false;

  /// An action may end after its screen has closed.
  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @protected
  Future<void> runAction(CommandAction0<T> action) => _run(action);

  Future<void> _run(CommandAction0<T> action) async {
    if (_running) return;
    _running = true;
    _result = null;
    notifyListeners();
    try {
      _result = await action();
    } on Exception catch (e) {
      // Such as the phone's storage failing: the screen still gets an answer.
      debugPrint('A command failed: $e');
      _result = Result.failure(e);
    } catch (e, stack) {
      // A bug in the app: the screen gets an answer, and developers still see it.
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack, library: 'command'));
      _result = Result.failure(Exception('$e'));
    } finally {
      _running = false;
      notifyListeners();
    }
  }
}

/// A command with no argument.
class Command0<T> extends Command<T> {
  Command0(this._action);

  final CommandAction0<T> _action;

  Future<void> execute() => _run(_action);
}

/// A command with one argument (use a record for more than one value).
class Command1<T, A> extends Command<T> {
  Command1(this._action);

  final CommandAction1<T, A> _action;

  Future<void> execute(A argument) => _run(() => _action(argument));
}
