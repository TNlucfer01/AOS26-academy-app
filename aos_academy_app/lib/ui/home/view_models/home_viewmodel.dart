// AOS26: A-05 Home, top part (ticket #6): tiles for students used out of the
// limit, credits left and the plan end date, and the plan warning.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/home/home_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/home_summary.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required HomeRepository homeRepository}) : _home = homeRepository {
    _home.addListener(notifyListeners);
    load = Command0<void>(_load)..execute();
  }

  final HomeRepository _home;

  late final Command0<void> load;

  HomeSummary? get summary => _home.summary;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  Future<Result<void>> _load() async => switch (await _home.refresh()) {
        Ok() => const Result.ok(null),
        Failure(:final error) => Result.failure(error),
      };

  @override
  void dispose() {
    _home.removeListener(notifyListeners);
    super.dispose();
  }
}
