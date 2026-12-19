// AOS26: the academy's students from the backend. The server narrows every
// list to the logged-in academy (#2).

import '../../../domain/models/student.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import 'students_repository.dart';

class StudentsRepositoryRemote implements StudentsRepository {
  StudentsRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<StudentList>> getStudents(StudentFilter filter) => _api.getStudents(filter);
}
