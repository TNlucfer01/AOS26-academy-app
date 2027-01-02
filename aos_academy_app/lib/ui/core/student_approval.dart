// AOS26: approving one waiting student (#9), from a row on Students and from
// Needs you on Home (AD-40). The question and the login that shows once are
// in ui/approve_student.dart.

import '../../data/repositories/students/students_repository.dart';
import '../../domain/models/student.dart';
import '../../domain/models/student_page.dart';
import '../../utils/command.dart';
import '../../utils/format.dart';
import '../../utils/result.dart';
import 'command_api_error.dart';

class StudentApproval {
  StudentApproval({required this._students}) {
    approve = Command1<SavedStudent, int>(_students.approveStudent);
  }

  final StudentsRepository _students;

  /// Makes and sends the login, which is shown once.
  late final Command1<SavedStudent, int> approve;

  /// The refusal from the last Approve, with its ways out.
  Refusal? get refusal => approve.refusal;

  /// Where Approve sends the login, in words for its question. The server
  /// picks the channels (AD-35).
  Future<String> sendsTo(int studentId) async {
    final result = await _students.getStudent(studentId);
    if (result is! Ok<StudentPage>) return 'The login will be sent to the parent.';
    final StudentPage(:detail, :loginChannels) = result.value;
    final ways = [
      for (final c in loginChannels)
        if (detail.loginAddress(c) case final to?) '${c.inSentence} to ${formatPhone(to)}',
    ];
    return ways.isEmpty
        ? 'There is nowhere saved to send the login, so it will not be sent. It shows once here.'
        : 'The login will be sent ${ways.join(' and ')}.';
  }

  void dispose() => approve.dispose();
}
