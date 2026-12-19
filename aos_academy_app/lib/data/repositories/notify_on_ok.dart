// AOS26: shared mutation notification helper for ChangeNotifier repositories.

import 'package:flutter/foundation.dart';

import '../../utils/result.dart';

/// Notifies listening view models after a repository call finishes with [Ok].
mixin NotifyOnOk on ChangeNotifier {
  @protected
  Future<Result<T>> notifyOnOk<T>(Future<Result<T>> call) async {
    final result = await call;
    if (result is Ok<T>) notifyListeners();
    return result;
  }
}
