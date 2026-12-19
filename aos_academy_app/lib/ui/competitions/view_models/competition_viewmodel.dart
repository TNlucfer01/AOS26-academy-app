// AOS26: A-10 One competition (ticket #13): its details and this academy's
// own registrations, paid or not, with the slot. Register (#14) and pay,
// move or withdraw (#15) build on this screen.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/competition.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class CompetitionViewModel extends ChangeNotifier {
  CompetitionViewModel({required CompetitionsRepository competitionsRepository, required this.competitionId})
      : _competitions = competitionsRepository {
    load = Command0<void>(_load)..execute();
    _competitions.addListener(_reload);
  }

  final CompetitionsRepository _competitions;
  final int competitionId;

  late final Command0<void> load;

  CompetitionEntries? _entries;
  CompetitionEntries? get entries => _entries;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  void _reload() => load.execute();

  Future<Result<void>> _load() async {
    final result = await _competitions.getEntries(competitionId);
    if (result case Ok(:final value)) {
      _entries = value;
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
