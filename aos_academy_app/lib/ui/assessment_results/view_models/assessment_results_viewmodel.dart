// AOS26: A-12 Assessment results (ticket #18): grouped by level, sorted by
// marks, with Rank in Level N; tapping a row opens the student page. Not
// taken yet at the bottom, with one Remind. Students see their marks on
// submit, so there is no release step. While it is running the academy can
// Close early or move the end time (#19, AD-12), and add students or remove
// those who haven't started (#20, AD-14).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/services/external_link_service.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

class AssessmentResultsViewModel extends ChangeNotifier with SearchQuery {
  AssessmentResultsViewModel({
    required AssessmentsRepository assessmentsRepository,
    required this.assessmentId,
    ExternalLinkService? links,
  }) : _assessments = assessmentsRepository,
       _links = links {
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
  }

  final AssessmentsRepository _assessments;
  final ExternalLinkService? _links;
  final int assessmentId;

  /// Share results with families (#135): each level's students with their
  /// rank and marks as the server words them.
  String get shareText {
    final r = results;
    if (r == null) return '';
    final lines = ['${r.name} results'];
    for (final level in r.levels) {
      if (level.rows.isEmpty) continue;
      lines
        ..add('')
        ..add(level.levelName);
      for (final row in level.rows) {
        lines.add('${row.rank == null ? '' : '#${row.rank} '}${row.name}: ${row.marksWords}');
      }
    }
    return lines.join('\n');
  }

  /// Opens WhatsApp with [shareText] ready. Returns false when it could not.
  Future<bool> share() async {
    final links = _links;
    if (links == null || results == null) return false;
    return links.open(Uri.https('wa.me', '/', {'text': shareText}));
  }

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
