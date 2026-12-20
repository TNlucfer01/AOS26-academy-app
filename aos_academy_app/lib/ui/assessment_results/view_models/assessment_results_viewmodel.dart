// AOS26: A-12 Assessment results (ticket #18): grouped by level, sorted by
// marks, with Rank in Level N; tapping a row opens the student page. Not
// taken yet at the bottom, with one Remind. Students see their marks on
// submit, so there is no release step. While it is running the academy can
// Close early or move the end time (#19, AD-12), and add students or remove
// those who haven't started (#20, AD-14).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class AssessmentResultsViewModel extends ChangeNotifier {
  AssessmentResultsViewModel({required AssessmentsRepository assessmentsRepository, required this.assessmentId})
      : _assessments = assessmentsRepository {
    load = ScreenLoader<AssessmentResults>(
      () => _assessments.getResults(assessmentId),
      reloadOn: _assessments,
    );
    remind = Command0<int>(() => _assessments.remind(assessmentId));
    close = Command0<int>(_close);
    moveEnd = Command1<DateTime, DateTime>(_moveEnd);
    loadChoices = Command0<AddChoices>(() => _assessments.getAddChoices(assessmentId));
    addStudents = Command1<int, List<int>>((ids) => _assessments.addStudents(assessmentId, ids));
    removeStudent = Command1<int, int>((studentId) => _assessments.removeStudent(assessmentId, studentId));
    loadHardestQuestion = Command1<HardestQuestionDetail, ({int level, int position})>(
      (arg) => _assessments.getHardestQuestion(assessmentId, arg.level, arg.position),
    );
  }

  final AssessmentsRepository _assessments;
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

  /// Adds students (#20). Returns how many.
  late final Command1<int, List<int>> addStudents;

  /// Removes a student who hasn't started (#20). Returns the credits back.
  late final Command1<int, int> removeStudent;

  /// Loads wrong students and their answers for one hardest question (#83).
  late final Command1<HardestQuestionDetail, ({int level, int position})> loadHardestQuestion;

  /// A change is under way: the change buttons wait, so they can't race.
  bool get changing =>
      close.running || moveEnd.running || loadChoices.running || addStudents.running || removeStudent.running;

  String _search = '';

  AssessmentResults? get results => load.value;

  String? get loadError => load.errorMessage;

  String get search => _search;

  void setSearch(String value) {
    if (_search == value) return;
    _search = value;
    notifyListeners();
  }

  bool _matchesSearch(String name, String? rollNo) {
    final q = _search.trim().toLowerCase();
    if (q.isEmpty) return true;
    if (name.toLowerCase().contains(q)) return true;
    return rollNo != null && rollNo.toLowerCase().contains(q);
  }

  /// Results grouped by level, filtered by [search] (name or roll no).
  List<LevelResults> get filteredLevels {
    final r = results;
    if (r == null) return const [];
    final q = _search.trim();
    if (q.isEmpty) return r.levels;
    return [
      for (final level in r.levels)
        if (level.rows.where((row) => _matchesSearch(row.name, row.rollNo)).toList() case final rows when rows.isNotEmpty)
          LevelResults(
            level: level.level,
            levelName: level.levelName,
            rows: rows,
            hardestQuestions: level.hardestQuestions,
          ),
    ];
  }

  /// Not taken yet, filtered by [search] (name or roll no).
  List<NotTaken> get filteredNotTaken {
    final r = results;
    if (r == null) return const [];
    final q = _search.trim();
    if (q.isEmpty) return r.notTaken;
    return [
      for (final n in r.notTaken)
        if (_matchesSearch(n.name, n.rollNo)) n,
    ];
  }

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
    loadHardestQuestion.dispose();
    super.dispose();
  }
}
