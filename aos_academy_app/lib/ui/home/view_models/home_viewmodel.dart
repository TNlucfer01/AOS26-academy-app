// AOS26: A-05 Home: tiles for students used out of the limit, credits left
// and the plan end date, and the plan warning (#6); then Needs you, the last
// test, the top student per level and recent assessments (#7).

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/home/home_repository.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required HomeRepository homeRepository, StudentsRepository? studentsRepository})
      : _home = homeRepository,
        _students = studentsRepository {
    _home.addListener(notifyListeners);
    _students?.addListener(_reload);
    load = Command0<void>(_load)..execute();
  }

  final HomeRepository _home;
  final StudentsRepository? _students;

  /// A student was added or approved: the tiles and Needs you changed.
  void _reload() => load.execute();

  late final Command0<void> load;

  HomeSummary? get summary => _home.summary;

  HomeActivity? _activity;

  /// Null until loaded; Home still shows the tiles if only this part fails.
  HomeActivity? get activity => _activity;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  Future<Result<void>> _load() async {
    final results = await (_home.refresh(), _home.getActivity()).wait;
    if (results.$2 case Ok(:final value)) {
      _activity = value;
      notifyListeners();
    }
    return switch (results.$1) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _home.removeListener(notifyListeners);
    _students?.removeListener(_reload);
    super.dispose();
  }
}
