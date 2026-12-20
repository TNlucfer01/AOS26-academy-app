// AOS26: the academy's students (A-06 onward). Screens that show students
// (Students, Home) listen and reload when a student is added or changed.

import 'package:flutter/foundation.dart';

import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/result.dart';

abstract class StudentsRepository extends ChangeNotifier {
  Future<Result<StudentList>> getStudents(StudentFilter filter);

  /// Add student (#9). [approve] = Add and send login; otherwise Save for later.
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve});

  /// The student page (#10): details, marks, certificates and level changes.
  Future<Result<StudentPage>> getStudent(int id);

  /// Approve a waiting student (#9): makes and sends the login.
  Future<Result<SavedStudent>> approveStudent(int id);

  /// Edit the details (#11). The level is changed only with a reason (#12).
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details);

  /// Send login again (#11): a new password, sent and shown once.
  Future<Result<StudentLogin>> sendLoginAgain(int id);

  /// Change level with a reason (#12), for one or many students. Each is
  /// saved as a Promotion. Returns how many changed.
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason});

  /// Delete (#11), after the academy typed the name.
  Future<Result<void>> deleteStudent(int id, {required String confirmName});

  /// Archive (#92, AD-21): the student can't log in and frees a place;
  /// every result stays. Refused with the server's reason.
  Future<Result<StudentDetail>> archiveStudent(int id);

  /// Unarchive (#92): back as Active, refused at the student limit.
  Future<Result<StudentDetail>> unarchiveStudent(int id);

  /// The Promote tab (#21): students with their marks, filtered.
  Future<Result<PromoteList>> getPromoteList(PromoteFilter filter);

  /// Promote (#21): each student moves up one level with the reason; a
  /// Promotion and a certificate are saved.
  Future<Result<List<Promoted>>> promote(List<int> studentIds, {required String reason});

  /// Messages sent to this academy's families (#21), or one student's (A-09).
  Future<Result<List<FamilyMessage>>> getFamilyMessages({String search = '', int? studentId});
}
