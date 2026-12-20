// AOS26: Edit student (ticket #11). The level is not on this form: changing
// it needs a reason and is saved as a Promotion (#12).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';
import '../../../utils/result.dart';

class EditStudentViewModel extends ChangeNotifier {
  EditStudentViewModel({required StudentsRepository studentsRepository, required this.detail})
      : _students = studentsRepository {
    save = Command1<StudentDetail, NewStudent>(
      (details) => _students.updateStudent(detail.student.id, details),
    );
  }

  final StudentsRepository _students;

  /// The details as they were when the form opened.
  final StudentDetail detail;

  late final Command1<StudentDetail, NewStudent> save;

  ApiException? get error => save.apiError;

  String? fieldError(String field) => save.fieldError(field);

  bool get saved => save.result is Ok<StudentDetail>;

  @override
  void dispose() {
    save.dispose();
    super.dispose();
  }
}
