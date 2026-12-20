// AOS26: AssessmentsRepository on the backend's academy routes.

import '../../../domain/models/assessment.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';
import 'assessments_repository.dart';

class AssessmentsRepositoryRemote extends AssessmentsRepository with NotifyOnOk {
  AssessmentsRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<List<Assessment>>> getAssessments() => _api.getAssessments();

  @override
  Future<Result<AssessmentForm>> getForm() => _api.getAssessmentForm();

  @override
  Future<Result<Assessment>> getAssessment(int id) => _api.getAssessment(id);

  @override
  Future<Result<Assessment>> saveDraft(AssessmentDraft draft, {int? id}) =>
      notifyOnOk(id == null ? _api.createAssessmentDraft(draft) : _api.updateAssessmentDraft(id, draft));

  @override
  Future<Result<SendResult>> send(int id) => notifyOnOk(_api.sendAssessment(id));

  @override
  Future<Result<AssessmentResults>> getResults(int id) => _api.getAssessmentResults(id);

  @override
  Future<Result<HardestQuestionDetail>> getHardestQuestion(int id, int level, int position) =>
      _api.getHardestQuestion(id, level, position);

  @override
  Future<Result<int>> remind(int id) => _api.remindNotTaken(id);

  @override
  Future<Result<CloseResult>> close(int id) => notifyOnOk(_api.closeAssessment(id));

  @override
  Future<Result<Assessment>> moveEnd(int id, DateTime endsAt) => notifyOnOk(_api.moveEndTime(id, endsAt));

  @override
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

  @override
  Future<Result<int>> addStudents(int id, List<int> studentIds) =>
      notifyOnOk(_api.addAssessmentStudents(id, studentIds));

  @override
  Future<Result<int>> removeStudent(int id, int studentId) => notifyOnOk(_api.removeAssessmentStudent(id, studentId));

  @override
  Future<Result<AttemptReview>> getAttemptReview(int attemptId) => _api.getAttemptReview(attemptId);
}
