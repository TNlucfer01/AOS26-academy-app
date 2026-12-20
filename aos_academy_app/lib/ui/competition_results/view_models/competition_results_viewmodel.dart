// AOS26: state and filtering for the Competition Results screen.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

typedef CompetitionLevelGroup = ({
  int level,
  String levelName,
  List<CompetitionResultRow> rows,
});

class CompetitionResultsViewModel extends ChangeNotifier with SearchQuery {
  CompetitionResultsViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.competitionId,
  }) : _competitions = competitionsRepository {
    load = Command0(_load)..execute();
  }

  final CompetitionsRepository _competitions;
  final int competitionId;

  late final Command0<void> load;

  CompetitionResults? _data;
  CompetitionResults? get data => _data;
  bool get loaded => _data != null;
  String? get loadError => load.errorMessage;

  int? _selectedLevel;
  int? get selectedLevel => _selectedLevel;

  List<LevelChoice> get levelChoices {
    final rows = _data?.results ?? const <CompetitionResultRow>[];
    final seen = <int, String>{};
    for (final r in rows) {
      seen.putIfAbsent(r.level, () => r.levelName);
    }
    final levels = seen.keys.toList()..sort();
    return [for (final l in levels) LevelChoice(value: l, words: seen[l]!)];
  }

  List<CompetitionLevelGroup> get groupedResults {
    final rows = _data?.results ?? const <CompetitionResultRow>[];
    final groups = <int, List<CompetitionResultRow>>{};
    final names = <int, String>{};
    for (final r in rows) {
      if (_selectedLevel != null && r.level != _selectedLevel) continue;
      if (!_matchesQuery(searchQuery, name: r.studentName, rollNo: r.rollNo)) continue;
      groups.putIfAbsent(r.level, () => []).add(r);
      names[r.level] = r.levelName;
    }
    final levels = groups.keys.toList()..sort();
    return [
      for (final level in levels)
        (
          level: level,
          levelName: names[level]!,
          rows: groups[level]!
            ..sort((a, b) {
              if (a.absent != b.absent) return a.absent ? 1 : -1;
              if (a.rankInLevel != null && b.rankInLevel != null) {
                final c = a.rankInLevel!.compareTo(b.rankInLevel!);
                if (c != 0) return c;
              }
              return a.studentName.toLowerCase().compareTo(b.studentName.toLowerCase());
            }),
        ),
    ];
  }

  void selectLevel(int? level) {
    final next = _selectedLevel == level ? null : level;
    if (_selectedLevel == next) return;
    _selectedLevel = next;
    notifyListeners();
  }

  static bool _matchesQuery(String query, {required String name, String? rollNo}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) || (rollNo?.toLowerCase().contains(q) ?? false);
  }

  Future<Result<void>> _load() async {
    final result = await _competitions.getResults(competitionId);
    if (result case Ok(:final value)) {
      _data = value;
      notifyListeners();
      return const Result.ok(null);
    }
    return Result.failure((result as Failure<CompetitionResults>).error);
  }
}
