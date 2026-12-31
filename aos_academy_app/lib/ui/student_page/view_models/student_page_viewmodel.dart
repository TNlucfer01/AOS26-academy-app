// AOS26: A-08 Student page (ticket #10). Reloads when the student changes
// (edit, level change, login) through the students repository. Send login
// again and Delete (#11). Archive and Unarchive (#92, AD-21).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/groups/groups_repository.dart';
import '../../../data/services/external_link_service.dart';
import '../../../utils/whatsapp.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/login_channel.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_group.dart';
import '../../../domain/models/student_page.dart';
import '../../../domain/models/student_sums.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class StudentPageViewModel extends ChangeNotifier {
  StudentPageViewModel({
    required StudentsRepository studentsRepository,
    required this.studentId,
    this._groupsRepository,
    this._links,
  }) : _students = studentsRepository {
    moveToGroup = Command1<void, int?>(_moveToGroup);
    sendLoginAgain = Command1<StudentLogin, Set<LoginChannel>>((channels) => _students.sendLoginAgain(studentId, channels));
    archive = Command0<StudentDetail>(() => _students.archiveStudent(studentId));
    unarchive = Command0<StudentDetail>(() => _students.unarchiveStudent(studentId));
    delete = Command1<void, String>((typed) => _students.deleteStudent(studentId, confirmName: typed));
    // From the moment it is deleted the page is gone: don't ask for it again.
    // The change is told before Delete has finished, so running counts too.
    load = ScreenLoader<StudentPage>(
      _fetch,
      reloadOn: _students,
      shouldReload: () => !delete.running && !delete.completed,
    );
  }

  final StudentsRepository _students;
  final GroupsRepository? _groupsRepository;
  final int studentId;
  final ExternalLinkService? _links;

  /// Opens the phone's dialler with [number] filled in.
  Future<bool> call(String number) async => await _links?.open(phoneLink(number)) ?? false;

  /// Opens the WhatsApp chat with [number].
  Future<bool> openWhatsApp(String number) async {
    final link = whatsappLink(number);
    return link != null && (await _links?.open(link) ?? false);
  }

  late final ScreenLoader<StudentPage> load;

  /// Send login, on the channels the academy ticked (AD-35).
  late final Command1<StudentLogin, Set<LoginChannel>> sendLoginAgain;

  /// Archive / Unarchive (#92). The page reloads through the repository.
  late final Command0<StudentDetail> archive;
  late final Command0<StudentDetail> unarchive;

  /// Delete, with the name the academy typed.
  late final Command1<void, String> delete;

  List<FamilyMessage> _messages = const [];
  String? _messagesError;

  /// Messages sent to this family (#84, A-09).
  List<FamilyMessage> get messages => _messages;
  String? get messagesError => _messagesError;

  StudentSums? _sums;

  /// Strong and weak sums (AD-38); null when there is nothing to show yet.
  StudentSums? get sums => _sums == null || _sums!.types.isEmpty ? null : _sums;

  GroupList? _groupList;

  /// The academy's groups (AD-39); null when there are none, or this student
  /// can't be in one.
  GroupList? get groups {
    final list = _groupList;
    return list == null || list.groups.isEmpty || !list.has(studentId) ? null : list;
  }

  /// Into a group, or out of theirs (null).
  late final Command1<void, int?> moveToGroup;

  Future<Result<void>> _moveToGroup(int? groupId) async {
    final result = await _groupsRepository!.moveStudent(studentId, groupId);
    if (result is Ok<void>) await load.execute();
    return result;
  }

  Future<Result<StudentPage>> _fetch() async {
    final (pageResult, messagesResult, sumsResult, groups) = await (
      _students.getStudent(studentId),
      _students.getFamilyMessages(studentId: studentId),
      _students.getStudentSums(studentId),
      _groupsRepository?.groupsIfAny() ?? Future<GroupList?>.value(),
    ).wait;
    _groupList = groups ?? _groupList;
    if (sumsResult case Ok(:final value)) _sums = value;
    switch (messagesResult) {
      case Ok<FamilyMessagesPart>(:final value):
        _messages = value.messages;
        _messagesError = null;
      case Failure<FamilyMessagesPart>(:final error):
        _messages = const [];
        _messagesError = switch (error) {
          final ApiException e => e.message,
          _ => defaultErrorMessage,
        };
    }
    return pageResult;
  }

  /// The typed name matches the student's name exactly (spaces aside).
  bool nameMatches(String typed) => page != null && typed.trim() == page!.detail.student.name.trim();

  /// Why this student can't be archived, in the server's words (or ours if it
  /// sent none); null when the academy may be asked to confirm.
  String? get archiveRefusal {
    final decision = page?.canArchive;
    if (decision == null || decision.ok) return null;
    final reason = decision.reason ?? '';
    return reason.isEmpty ? "This student can't be made inactive right now. Please try again later." : reason;
  }

  StudentPage? get page => load.value;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
