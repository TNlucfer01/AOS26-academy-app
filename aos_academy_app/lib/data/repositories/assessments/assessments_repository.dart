// AOS26: the academy's assessments (ticket #16 onward). The Assessments tab
// and Home listen, and reload after a draft is saved or an assessment sent.

import 'package:flutter/foundation.dart';

import '../../../domain/models/assessment.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';

class AssessmentsRepository extends ChangeNotifier with NotifyOnOk {
  AssessmentsRepository({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  /// Drafts, running and closed, with a count for each status chip (#137).
  Future<Result<AssessmentList>> getAssessments() => _api.getAssessments();

  /// Credits left, active students and each level's usual mix.
  Future<Result<AssessmentForm>> getForm() => _api.getAssessmentForm();

  /// One assessment, with its students and counts per level.
  Future<Result<Assessment>> getAssessment(int id) => _api.getAssessment(id);

  /// Save as draft: new when [id] is null.
  Future<Result<Assessment>> saveDraft(AssessmentDraft draft, {int? id}) =>
      notifyOnOk(id == null ? _api.createAssessmentDraft(draft) : _api.updateAssessmentDraft(id, draft));

  /// Send a saved draft (#17): holds credits, copies questions, messages parents.
  Future<Result<SendResult>> send(int id) => notifyOnOk(_api.sendAssessment(id));

  /// Results by level, and who hasn't taken it (#18).
  Future<Result<AssessmentResults>> getResults(int id) => _api.getAssessmentResults(id);

  /// Messages the parents of those who haven't taken it. Returns how many.
  Future<Result<int>> remind(int id) => _api.remindNotTaken(id);

  /// Close early (#19): students who never started get their credit back.
  Future<Result<CloseResult>> close(int id) => notifyOnOk(_api.closeAssessment(id));

  /// Moves the end time of a running assessment (#19).
  Future<Result<Assessment>> moveEnd(int id, DateTime endsAt) => notifyOnOk(_api.moveEndTime(id, endsAt));

  /// Active students eligible to be added after Send (#20), with credits left.
  Future<Result<AddChoices>> getAddChoices(int id) async {
    final (assessment, form) = await (_api.getAssessment(id), _api.getAssessmentForm()).wait;
    if (assessment case Failure(:final error)) return Result.failure(error);
    if (form case Failure(:final error)) return Result.failure(error);
    final a = (assessment as Ok<Assessment>).value;
    final f = (form as Ok<AssessmentForm>).value;
    return Result.ok((
      creditsLeft: f.creditsLeft,
      students: a.addableStudents(f.students),
    ));
  }

  /// Adds students after Send (#20): a credit held each. Returns how many.
  Future<Result<int>> addStudents(int id, List<int> studentIds) =>
      notifyOnOk(_api.addAssessmentStudents(id, studentIds));

  /// Removes a student who hasn't started (#20). Returns the credits back.
  Future<Result<int>> removeStudent(int id, int studentId) => notifyOnOk(_api.removeAssessmentStudent(id, studentId));

  /// One attempt question by question (#82).
  Future<Result<AttemptReview>> getAttemptReview(int attemptId) => _api.getAttemptReview(attemptId);
}
