// AOS26: A-12 Assessment results (ticket #18): grouped by level, sorted by
// marks, with Rank in Level N; tapping a row opens the student page. Not
// taken yet at the bottom, with one Remind. Students see their marks on
// submit, so there is no release step. While it is running the academy can
// Close early or move the end time (#19, AD-12), and add students or remove
// those who haven't started (#20, AD-14).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/academy_changes.dart';
import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/repositories/groups/groups_repository.dart';
import '../../../domain/models/assessment.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

class AssessmentResultsViewModel extends ChangeNotifier with SearchQuery {
  AssessmentResultsViewModel({
    required AssessmentsRepository assessmentsRepository,
    required this.assessmentId,
    this._groupsRepository,
  }) : _assessments = assessmentsRepository {
    load = ScreenLoader<AssessmentResults>(
      () => _assessments.getResults(assessmentId),
      reloadOn: _assessments.when(const {Fact.assessments, Fact.students}),
    );
    remind = Command0<int>(() => _assessments.remind(assessmentId));
    close = Command0<int>(_close);
    moveEnd = Command1<DateTime, DateTime>(_moveEnd);
    loadChoices = Command0<AddChoices>(_loadChoices);
    addStudents = Command1<int, List<int>>((ids) => _assessments.addStudents(assessmentId, ids));
    removeStudent = Command1<int, int>((studentId) => _assessments.removeStudent(assessmentId, studentId));
  }

  final AssessmentsRepository _assessments;
  final GroupsRepository? _groupsRepository;
  final int assessmentId;

  late final ScreenLoader<AssessmentResults> load;

  /// Messages the parents of those who haven't taken it.
  late final Command0<int> remind;

  /// Close early (#19). Returns how many credits came back.
  late final Command0<int> close;

  /// Moves the end time (#19). Returns the new end.
  late final Command1<DateTime, DateTime> moveEnd;

  /// Who can be added (#20): active students not in it yet, in a level it
  /// has a paper for (the server copied one per level at Send).
  late final Command0<AddChoices> loadChoices;

  /// The academy's groups for Add students (AD-39), or null when they didn't load.
  GroupList? get groups => _groupList;
  GroupList? _groupList;

  Future<Result<AddChoices>> _loadChoices() async {
    final (choices, groups) = await (
      _assessments.getAddChoices(assessmentId),
      _groupsRepository?.groupsIfAny() ?? Future<GroupList?>.value(),
    ).wait;
    _groupList = groups;
    return choices;
  }

  /// Adds students (#20). Returns how many.
  late final Command1<int, List<int>> addStudents;

  /// Removes a student who hasn't started (#20). Returns the credits back.
  late final Command1<int, int> removeStudent;

  /// A change is under way: the change buttons wait, so they can't race.
  bool get changing =>
      close.running || moveEnd.running || loadChoices.running || addStudents.running || removeStudent.running;

  AssessmentResults? get results => load.value;

  String? get loadError => load.errorMessage;

  List<LevelResults> get filteredLevels {
    final all = results?.levels ?? const <LevelResults>[];
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return all;
    return [
      for (final level in all)
        if (_matchingRows(level.rows, q) case final rows when rows.isNotEmpty)
          LevelResults(level: level.level, levelName: level.levelName, rows: rows),
    ];
  }

  bool get hasNoSearchMatches =>
      searchQuery.trim().isNotEmpty && filteredLevels.isEmpty && (results?.levels.isNotEmpty ?? false);

  static List<ResultRow> _matchingRows(List<ResultRow> rows, String q) => [
        for (final row in rows)
          if (row.name.toLowerCase().contains(q) || (row.rollNo?.toLowerCase().contains(q) ?? false)) row,
      ];

  Future<Result<int>> _close() async => switch (await _assessments.close(assessmentId)) {
        Ok(:final value) => Result.ok(value.creditsReturned),
        Failure(:final error) => Result.failure(error),
      };

  Future<Result<DateTime>> _moveEnd(DateTime endsAt) async => switch (await _assessments.moveEnd(assessmentId, endsAt)) {
        Ok(:final value) => Result.ok(value.endsAt ?? endsAt),
        Failure(:final error) => Result.failure(error),
      };

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
