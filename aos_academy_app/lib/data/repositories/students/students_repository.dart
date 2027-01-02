// AOS26: the academy's students (A-06 onward). Screens that show students
// (Students, Home) listen and reload when a student is added or changed.
// The server narrows every list to the logged-in academy (#2).

import 'dart:typed_data';

import '../../../domain/models/login_channel.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_import.dart';
import '../../../domain/models/student_page.dart';
import '../../../domain/models/student_sums.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../academy_changes.dart';

class StudentsRepository extends AcademyRepository {
  StudentsRepository({required ApiClient apiClient, required AcademyChanges changes})
      : _api = apiClient,
        super(changes, shows: const {Fact.students, Fact.messages});

  final ApiClient _api;

  /// Archive and Delete also free the student's place, take them out of tests
  /// they haven't started and withdraw their unpaid entries (AD-9, AD-21).
  static const _takenOutOfEverything = {Fact.students, Fact.plan, Fact.assessments, Fact.entries};

  Future<Result<StudentList>> getStudents(StudentFilter filter) => _api.getStudents(filter);

  /// The student page (#10): details, marks and level changes.
  Future<Result<StudentPage>> getStudent(int id) => _api.getStudent(id);

  /// Add student (#9). [approve] = Add and send login; otherwise Save for later.
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) =>
      changing({Fact.students, Fact.plan, Fact.messages}, _api.addStudent(student, approve: approve));

  /// Approve a waiting student (#9): makes and sends the login.
  Future<Result<SavedStudent>> approveStudent(int id) =>
      changing({Fact.students, Fact.plan, Fact.messages}, _api.approveStudent(id));

  /// The Excel template to fill in for an import (#199). Null when the server has none.
  Future<Result<Uint8List?>> getImportTemplate() => _api.fetchBytes('${_api.importTemplateUrl}');

  /// What an Excel file would add (#199). Saves nothing.
  Future<Result<ImportCheck>> checkImport(Uint8List file) => _api.checkStudentImport(file);

  /// Adds the file's good rows (#199), Waiting approval.
  Future<Result<ImportResult>> importStudents(Uint8List file) =>
      changing({Fact.students, Fact.plan}, _api.importStudents(file));

  /// How many [approveStudents] takes in one call: the server makes each
  /// password slowly, so more would time out.
  static const approveAtOnce = 5;

  /// Approves a few waiting students (#200). Whoever sends one call after
  /// another says [approvedMany] at the end, so the lists reload once.
  Future<Result<List<ApprovedStudent>>> approveStudents(List<int> ids) => _api.approveStudents(ids);

  void approvedMany() => changes.tell(const {Fact.students, Fact.plan, Fact.messages});

  /// Accuracy for each type of sum over the latest tests (AD-38).
  Future<Result<StudentSums>> getStudentSums(int id) => _api.getStudentSums(id);

  /// Edit the details (#11). The level is changed only with a reason (#12).
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) =>
      changing({Fact.students}, _api.updateStudent(id, details));

  /// Send login again (#11): a new password, sent on [channels] and shown once.
  Future<Result<StudentLogin>> sendLoginAgain(int id, Set<LoginChannel> channels) =>
      changing({Fact.students, Fact.messages}, _api.sendLoginAgain(id, channels));

  /// Archive (#92, AD-21): the student can't log in and frees a place;
  /// every result stays. Refused with the server's reason.
  Future<Result<StudentDetail>> archiveStudent(int id) =>
      changing(_takenOutOfEverything, _api.archiveStudent(id));

  /// Unarchive (#92): back as Active, refused at the student limit.
  Future<Result<StudentDetail>> unarchiveStudent(int id) => changing({Fact.students, Fact.plan}, _api.unarchiveStudent(id));

  /// Delete (#11), after the academy typed the name.
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) =>
      changing(_takenOutOfEverything, _api.deleteStudent(id, confirmName: confirmName));

  /// Change level with a reason (#12), for one or many students. Each is
  /// saved as a Promotion. Returns how many changed.
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) =>
      changing({Fact.students, Fact.messages}, _api.changeLevel(studentIds, toLevel: toLevel, reason: reason));

  /// Puts students back on the level they had before a change (#132).
  /// [oldLevels] maps a student id to that level. One level that is refused
  /// doesn't stop the others; returns how many students are back.
  Future<int> undoLevelChange(Map<int, int> oldLevels) async {
    var back = 0;
    for (final level in oldLevels.values.toSet()) {
      final ids = [
        for (final e in oldLevels.entries)
          if (e.value == level) e.key,
      ]..sort();
      if (await _api.changeLevel(ids, toLevel: level, reason: 'Undo') is Ok<int>) back += ids.length;
    }
    if (back > 0) changes.tell(const {Fact.students, Fact.messages});
    return back;
  }

  /// The Promote tab (#21): students with their marks, filtered.
  Future<Result<PromoteList>> getPromoteList(PromoteFilter filter) => _api.getPromoteList(filter);

  /// Promote (#21): each student moves up one level with the reason; a
  /// Promotion is saved. Refused when one is no longer on the level in
  /// [students]; every list of students then reloads.
  Future<Result<List<Promoted>>> promote(List<PromoteStudent> students, {required String reason}) async {
    final fromLevels = {for (final s in students) s.id: s.level};
    final result = await changing({Fact.students, Fact.messages}, _api.promote(fromLevels, reason: reason));
    if (result case Failure(error: ApiException(code: ApiErrorCodes.levelChanged))) {
      changes.tell(const {Fact.students});
    }
    return result;
  }

  /// An announcement (#140) to all families, or only to [level]'s. Returns how
  /// many it reached.
  Future<Result<int>> sendAnnouncement(String text, {int? level}) =>
      changing({Fact.messages}, _api.sendAnnouncement(text, level: level));

  /// One part of the messages sent to this academy's families (#21), or one student's (A-09).
  Future<Result<FamilyMessagesPart>> getFamilyMessages({
    String search = '',
    int? studentId,
    String? kind,
    DateTime? from,
    int? olderThan,
  }) =>
      _api.getFamilyMessages(search: search, studentId: studentId, kind: kind, from: from, olderThan: olderThan);
}
