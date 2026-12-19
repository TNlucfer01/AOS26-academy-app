// AOS26: A-08 Student page (ticket #10). Reloads when the student changes
// (edit, level change, login) through the students repository. Send login
// again and Delete (#11).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../change_level/view_models/change_level_viewmodel.dart';
import '../../core/command_api_error.dart';

class StudentPageViewModel extends ChangeNotifier {
  StudentPageViewModel({required StudentsRepository studentsRepository, required this.studentId})
      : _students = studentsRepository {
    sendLoginAgain = Command0<StudentLogin>(() => _students.sendLoginAgain(studentId));
    delete = Command1<void, String>((typed) => _students.deleteStudent(studentId, confirmName: typed));
    // After a delete the page is gone: don't ask for it again.
    load = ScreenLoader<StudentPage>(
      () => _students.getStudent(studentId),
      reloadOn: _students,
      shouldReload: () => !delete.completed,
    );
  }

  final StudentsRepository _students;
  final int studentId;

  late final ScreenLoader<StudentPage> load;

  /// The Change level sheet for this student (#12).
  ChangeLevelViewModel changeLevel() => ChangeLevelViewModel(
        studentsRepository: _students,
        studentIds: [studentId],
        currentLevel: page?.detail.student.level,
      );
  late final Command0<StudentLogin> sendLoginAgain;

  /// Delete, with the name the academy typed.
  late final Command1<void, String> delete;

  /// The typed name matches the student's name exactly (spaces aside).
  bool nameMatches(String typed) => page != null && typed.trim() == page!.detail.student.name.trim();

  /// Why the last action failed, in the server's words.
  String? actionError(Command<Object?> command) => command.errorMessage;

  StudentPage? get page => load.value;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
