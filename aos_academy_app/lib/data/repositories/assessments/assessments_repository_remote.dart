// AOS26: AssessmentsRepository on the backend's academy routes.

import '../../../domain/models/assessment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import 'assessments_repository.dart';

class AssessmentsRepositoryRemote extends AssessmentsRepository {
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
      _changed(id == null ? _api.createAssessmentDraft(draft) : _api.updateAssessmentDraft(id, draft));

  @override
  Future<Result<SendResult>> send(int id) => _changed(_api.sendAssessment(id));

  @override
  Future<Result<AssessmentResults>> getResults(int id) => _api.getAssessmentResults(id);

  @override
  Future<Result<int>> remind(int id) => _api.remindNotTaken(id);

  @override
  Future<Result<CloseResult>> close(int id) => _changed(_api.closeAssessment(id));

  @override
  Future<Result<Assessment>> moveEnd(int id, DateTime endsAt) => _changed(_api.moveEndTime(id, endsAt));

  @override
  Future<Result<int>> addStudents(int id, List<int> studentIds) =>
      _changed(_api.addAssessmentStudents(id, studentIds));

  @override
  Future<Result<int>> removeStudent(int id, int studentId) => _changed(_api.removeAssessmentStudent(id, studentId));

  /// Tells the listening screens to reload after a change that worked.
  Future<Result<T>> _changed<T>(Future<Result<T>> call) async {
    final result = await call;
    if (result is Ok<T>) notifyListeners();
    return result;
  }
}
