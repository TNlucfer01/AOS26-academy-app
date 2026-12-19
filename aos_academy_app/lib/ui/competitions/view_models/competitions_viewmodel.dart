// AOS26: A-09 Competitions tab (ticket #13): open competitions, and later
// ones this academy has students in. Works with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/competition.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class CompetitionsViewModel extends ChangeNotifier {
  CompetitionsViewModel({required CompetitionsRepository competitionsRepository})
      : _competitions = competitionsRepository {
    load = Command0<void>(_load)..execute();
    _competitions.addListener(_reload);
  }

  final CompetitionsRepository _competitions;

  late final Command0<void> load;

  List<Competition>? _list;
  List<Competition> get competitions => _list ?? const [];
  bool get loaded => _list != null;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  void _reload() => load.execute();

  Future<Result<void>> _load() async {
    final result = await _competitions.getCompetitions();
    if (result case Ok(:final value)) {
      _list = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _competitions.removeListener(_reload);
    super.dispose();
  }
}
