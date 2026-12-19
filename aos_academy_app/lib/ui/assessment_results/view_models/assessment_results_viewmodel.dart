// AOS26: A-12 Assessment results (ticket #18): grouped by level, sorted by
// marks, with Rank in Level N; tapping a row opens the student page. Not
// taken yet at the bottom, with one Remind. Students see their marks on
// submit, so there is no release step. While it is running the academy can
// Close early or move the end time (#19, AD-12), and add students or remove
// those who haven't started (#20, AD-14).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Who Add students can offer (#20), and the credits left to hold.
typedef AddChoices = ({int creditsLeft, List<AssessmentStudent> students});

class AssessmentResultsViewModel extends ChangeNotifier {
  AssessmentResultsViewModel({required AssessmentsRepository assessmentsRepository, required this.assessmentId})
      : _assessments = assessmentsRepository {
    load = Command0<void>(_load)..execute();
    remind = Command0<int>(() => _assessments.remind(assessmentId));
    close = Command0<int>(_close);
    moveEnd = Command1<DateTime, DateTime>(_moveEnd);
    loadChoices = Command0<AddChoices>(_loadChoices);
    addStudents = Command1<int, List<int>>(_addStudents);
    removeStudent = Command1<int, int>(_removeStudent);
  }

  final AssessmentsRepository _assessments;
  final int assessmentId;

  late final Command0<void> load;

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

  AssessmentResults? _results;
  AssessmentResults? get results => _results;

  String? errorOf(Command<Object?> command) => switch (command.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  Future<Result<void>> _load() async {
    final result = await _assessments.getResults(assessmentId);
    if (result case Ok(:final value)) {
      _results = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  Future<Result<int>> _close() async {
    final result = await _assessments.close(assessmentId);
    // Through the command, so a failed reload shows its error and Retry.
    if (result is Ok<CloseResult>) await load.execute();
    return switch (result) {
      Ok(:final value) => Result.ok(value.creditsReturned),
      Failure(:final error) => Result.failure(error),
    };
  }

  Future<Result<DateTime>> _moveEnd(DateTime endsAt) async {
    final result = await _assessments.moveEnd(assessmentId, endsAt);
    if (result is Ok<Assessment>) await load.execute();
    return switch (result) {
      Ok(:final value) => Result.ok(value.endsAt ?? endsAt),
      Failure(:final error) => Result.failure(error),
    };
  }

  Future<Result<AddChoices>> _loadChoices() async {
    final assessment = await _assessments.getAssessment(assessmentId);
    if (assessment is Failure<Assessment>) return Result.failure(assessment.error);
    final form = await _assessments.getForm();
    if (form is Failure<AssessmentForm>) return Result.failure(form.error);
    final a = (assessment as Ok<Assessment>).value;
    final f = (form as Ok<AssessmentForm>).value;
    final inIt = {for (final s in a.students) s.id};
    return Result.ok((
      creditsLeft: f.creditsLeft,
      students: [
        for (final s in f.students)
          if (!inIt.contains(s.id) && a.levels.contains(s.level)) s,
      ],
    ));
  }

  Future<Result<int>> _addStudents(List<int> studentIds) async {
    final result = await _assessments.addStudents(assessmentId, studentIds);
    if (result is Ok<int>) await load.execute();
    return result;
  }

  Future<Result<int>> _removeStudent(int studentId) async {
    final result = await _assessments.removeStudent(assessmentId, studentId);
    if (result is Ok<int>) await load.execute();
    return result;
  }
}
