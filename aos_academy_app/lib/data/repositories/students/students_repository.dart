// AOS26: the academy's students (A-06 onward, ticket #8).

import '../../../domain/models/student.dart';
import '../../../utils/result.dart';

abstract class StudentsRepository {
  Future<Result<StudentList>> getStudents(StudentFilter filter);
}
