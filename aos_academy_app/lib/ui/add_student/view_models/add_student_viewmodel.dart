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

  Refusal? get refusal => save.refusalBeside(_boxes.contains);

  static const _boxes = {'name', 'fatherName', 'motherName', 'parentPhone', 'whatsapp', 'email', 'level'};

  Map<String, String> _missing = {};

  String? fieldError(String field) => _missing[field] ?? save.fieldError(field);

  /// Flags every blank field at once, here, so an empty form never reaches
  /// the server (which only reports the first problem). Formats stay the server's job.
  void submit(NewStudent s, {required bool approve}) {
    _missing = {
      for (final (field, label, value) in [
        ('name', 'Full name', s.name),
        ('fatherName', "Father's name", s.fatherName),
        ('motherName', "Mother's name", s.motherName),
        ('parentPhone', 'Parent phone', s.parentPhone),
        ('whatsapp', 'WhatsApp', s.whatsapp),
        ('email', 'Parent email', s.email),
      ])
        if (value.trim().isEmpty) field: '$label is required.',
      if (s.level < 0) 'level': 'Choose a level.',
    };
    notifyListeners();
    if (_missing.isEmpty) save.execute((student: s, approve: approve));
  }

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
