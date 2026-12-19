// AOS26: A-07 Add student (ticket #9). Add and send login approves at once;
// Save for later leaves the student Waiting approval (it still holds a seat).
// The server checks every field, the student limit and the plan.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';
import '../../../utils/result.dart';

typedef AddRequest = ({NewStudent student, bool approve});

class AddStudentViewModel extends ChangeNotifier {
  AddStudentViewModel({required StudentsRepository studentsRepository}) : _students = studentsRepository {
    save = Command1<SavedStudent, AddRequest>(_save);
  }

  final StudentsRepository _students;

  /// Pre-level (0) and Level 1 to 8, with their names.
  static List<({int value, String name})> get levels => [for (final l in allLevels) (value: l, name: levelNameOf(l))];

  late final Command1<SavedStudent, AddRequest> save;

  /// Which button started the last save, to show its spinner.
  bool lastWasApprove = false;

  ApiException? get error => save.apiError;

  Refusal? get refusal => save.refusal;

  String? fieldError(String field) => save.fieldError(field);

  SavedStudent? get saved => switch (save.result) {
        Ok(:final value) => value,
        _ => null,
      };

  Future<Result<SavedStudent>> _save(AddRequest request) {
    lastWasApprove = request.approve;
    return _students.addStudent(request.student, approve: request.approve);
  }

  @override
  void dispose() {
    save.dispose();
    super.dispose();
  }
}
