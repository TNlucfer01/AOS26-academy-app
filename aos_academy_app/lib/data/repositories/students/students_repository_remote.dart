// AOS26: the academy's students from the backend. The server narrows every
// list to the logged-in academy (#2).

import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import 'students_repository.dart';

class StudentsRepositoryRemote extends StudentsRepository {
  StudentsRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<StudentList>> getStudents(StudentFilter filter) => _api.getStudents(filter);

  @override
  Future<Result<StudentPage>> getStudent(int id) => _api.getStudent(id);

  @override
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) =>
      _changed(_api.addStudent(student, approve: approve));

  @override
  Future<Result<SavedStudent>> approveStudent(int id) => _changed(_api.approveStudent(id));

  @override
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) =>
      _changed(_api.updateStudent(id, details));

  @override
  Future<Result<StudentLogin>> sendLoginAgain(int id) => _changed(_api.sendLoginAgain(id));

  @override
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) =>
      _changed(_api.deleteStudent(id, confirmName: confirmName));

  @override
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) =>
      _changed(_api.changeLevel(studentIds, toLevel: toLevel, reason: reason));

  /// Tells the listening screens to reload after a change that worked.
  Future<Result<T>> _changed<T>(Future<Result<T>> call) async {
    final result = await call;
    if (result is Ok<T>) notifyListeners();
    return result;
  }
}
