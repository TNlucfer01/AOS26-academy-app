// AOS26: A-08 Student page (ticket #10). Reloads when the student changes
// (edit, level change, login) through the students repository. Send login
// again and Delete (#11). Archive and Unarchive (#92, AD-21).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class StudentPageViewModel extends ChangeNotifier {
  StudentPageViewModel({required StudentsRepository studentsRepository, required this.studentId})
      : _students = studentsRepository {
    sendLoginAgain = Command0<StudentLogin>(() => _students.sendLoginAgain(studentId));
    archive = Command0<StudentDetail>(() => _students.archiveStudent(studentId));
    unarchive = Command0<StudentDetail>(() => _students.unarchiveStudent(studentId));
    delete = Command1<void, String>((typed) => _students.deleteStudent(studentId, confirmName: typed));
    // After a delete the page is gone: don't ask for it again.
    load = ScreenLoader<StudentPage>(
      _fetch,
      reloadOn: _students,
      shouldReload: () => !delete.completed,
    );
  }

  final StudentsRepository _students;
  final int studentId;

  late final ScreenLoader<StudentPage> load;
  late final Command0<StudentLogin> sendLoginAgain;

  /// Archive / Unarchive (#92). The page reloads through the repository.
  late final Command0<StudentDetail> archive;
  late final Command0<StudentDetail> unarchive;

  /// Delete, with the name the academy typed.
  late final Command1<void, String> delete;

  List<FamilyMessage> _messages = const [];

  /// Messages sent to this family (#84, A-09).
  List<FamilyMessage> get messages => _messages;

  Future<Result<StudentPage>> _fetch() async {
    final (pageResult, messagesResult) = await (
      _students.getStudent(studentId),
      _students.getFamilyMessages(studentId: studentId),
    ).wait;
    if (messagesResult case Ok<List<FamilyMessage>>(:final value)) {
      _messages = value;
    }
    return pageResult;
  }

  /// The typed name matches the student's name exactly (spaces aside).
  bool nameMatches(String typed) => page != null && typed.trim() == page!.detail.student.name.trim();

  StudentPage? get page => load.value;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
