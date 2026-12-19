// AOS26: A-08 Student page (ticket #10). Reloads when the student changes
// (edit, level change, login) through the students repository. Send login
// again and Delete (#11).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../change_level/view_models/change_level_viewmodel.dart';

class StudentPageViewModel extends ChangeNotifier {
  StudentPageViewModel({required StudentsRepository studentsRepository, required this.studentId})
      : _students = studentsRepository {
    load = Command0<void>(_load)..execute();
    sendLoginAgain = Command0<StudentLogin>(() => _students.sendLoginAgain(studentId));
    delete = Command1<void, String>((typed) => _students.deleteStudent(studentId, confirmName: typed));
    _students.addListener(_reload);
  }

  final StudentsRepository _students;
  final int studentId;

  late final Command0<void> load;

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
  bool nameMatches(String typed) => _page != null && typed.trim() == _page!.detail.student.name.trim();

  /// Why the last action failed, in the server's words.
  String? actionError(Command<Object?> command) => switch (command.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  StudentPage? _page;
  StudentPage? get page => _page;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  void _reload() {
    // After a delete the page is gone: don't ask for it again.
    if (!delete.completed) load.execute();
  }

  Future<Result<void>> _load() async {
    final result = await _students.getStudent(studentId);
    if (result case Ok(:final value)) {
      _page = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _students.removeListener(_reload);
    super.dispose();
  }
}
