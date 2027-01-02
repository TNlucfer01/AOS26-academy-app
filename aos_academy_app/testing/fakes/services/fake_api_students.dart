// AOS26: student domain JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeStudents on _FakeApiBase {
  static final _studentPath = RegExp(r'^/students/(\d+)$');
  static final _approvePath = RegExp(r'^/students/(\d+)/approve$');
  static final _loginPath = RegExp(r'^/students/(\d+)/login$');
  static final _sumsPath = RegExp(r'^/students/(\d+)/sums$');
  static final _archivePath = RegExp(r'^/students/(\d+)/(archive|unarchive)$');

  /// The filters the Students list asked with, in order.
  final List<StudentFilter> studentQueries = [];

  /// Every Change level sent (#12), in order.
  final List<({List<int> studentIds, int toLevel, String reason})> levelChanges = [];

  /// The passwords handed out by Add and send login and Approve, by student id.
  final Map<int, String> studentPasswords = {};

  /// What the chosen Excel file holds (#199): the good rows, and the rows the
  /// server leaves out. A test sets them; the fake reads no file.
  List<({int row, String name, int level})> importRows = [
    (row: 2, name: 'Divya', level: 2),
    (row: 3, name: 'Hari', level: 1),
  ];
  List<({int row, String name, List<String> reasons})> importToFix = [];
  List<({int row, String name, String reason})> importSkipped = [];

  /// Why the good rows can't be added, as the check says it; null when they can.
  ({String code, String message, List<String> offers})? importRefusal;

  /// The sizes in bytes of the files sent, checks and imports alike.
  final List<int> importFiles = [];

  /// The ids in each Approve several call (#200), in order.
  final List<List<int>> approveCalls = [];

  /// Where a login goes when nobody picks (AD-35): WhatsApp, with no email
  /// provider set up, as on the live server.
  List<String> loginChannels = const ['whatsapp'];

  /// The channels ticked in each Send login, in order.
  final List<List<String>> loginSendBy = [];

  /// The channels a student's login does not go on, and students the server
  /// won't approve.
  final Map<int, List<String>> loginFails = {};
  final Map<int, ({String code, String message, List<String> offers})> approveRefusals = {};

  FakeStudent? _ownStudent(FakeAcademy a, int id) =>
      students.where((s) => s.academyId == a.id && s.student.id == id).firstOrNull;

  http.Response? _routeStudents(
    String method,
    String path,
    Map<String, String> query,
    Map<String, dynamic> body,
    FakeAcademy a,
  ) {
    if (method == 'GET' && path == '/students') {
      final filter = StudentFilter(
        search: query['search'] ?? '',
        level: query['level'] == null ? null : int.tryParse(query['level']!),
        status: query['status'],
      );
      studentQueries.add(filter);
      final search = filter.search.trim().toLowerCase();
      final matched = [
        for (final s in students)
          if (s.academyId == a.id &&
              (search.isEmpty || s.student.name.toLowerCase().contains(search)) &&
              (filter.level == null || s.student.level == filter.level) &&
              // No status chip hides Archived students (#92), as the server does.
              (filter.status == null ? !s.student.archived : s.student.status.wire == filter.status))
            s.student,
      ];
      return _jsonOk(WireFixtures.studentList(
        matched,
        academyStudents: [for (final s in students) if (s.academyId == a.id) s.student],
      ));
    }

    if (method == 'POST' && path == '/students') {
      final id = 100 + students.length;
      final added = fakeStudent(id, (body['name'] as String).trim(), (body['level'] as num).toInt(), waiting: true);
      students.add(FakeStudent(a.id, added)
        ..parentPhone = body['parentPhone'] as String
        ..whatsapp = body['whatsapp'] as String);
      if (body['approve'] != true) return _jsonOk(WireFixtures.savedStudent(added));
      return _approve(a, id);
    }

    if (method == 'POST' && path == '/students/level') {
      final studentIds = ((body['studentIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final toLevel = (body['toLevel'] as num).toInt();
      final reason = body['reason'] as String;
      final rows = students.where((s) => s.academyId == a.id && studentIds.contains(s.student.id)).toList();
      if (rows.length != studentIds.toSet().length) {
        return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      }
      levelChanges.add((studentIds: studentIds, toLevel: toLevel, reason: reason));
      var changed = 0;
      for (final row in rows.where((r) => r.student.level != toLevel)) {
        final s = row.student;
        row.student = Student(
          id: s.id,
          name: s.name,
          level: toLevel,
          levelName: levelNameOf(toLevel),
          status: s.status,
          statusWords: s.statusWords,
          rollNo: s.rollNo,
        );
        changed++;
      }
      return _jsonOk({'changed': changed, 'toLevel': toLevel, 'toLevelName': levelNameOf(toLevel)});
    }

    if (method == 'POST' && path == '/students/import/check') {
      importFiles.add(base64Decode(body['file'] as String).length);
      return _jsonOk({
        ...WireFixtures.importLeftOut(toFix: importToFix, skipped: importSkipped),
        'ready': [
          for (final r in importRows) {'row': r.row, 'name': r.name, 'levelName': levelNameOf(r.level)},
        ],
        'places': {'used': a.studentsUsed, 'limit': a.studentLimit, 'free': a.studentLimit - a.studentsUsed},
        'refusal': switch (importRefusal) {
          final r? => {'code': r.code, 'message': r.message, 'offers': r.offers},
          null => null,
        },
      });
    }

    if (method == 'POST' && path == '/students/import') {
      importFiles.add(base64Decode(body['file'] as String).length);
      final added = <Student>[];
      for (final r in importRows) {
        final student = fakeStudent(100 + students.length, r.name, r.level, waiting: true);
        students.add(FakeStudent(a.id, student));
        added.add(student);
      }
      return _jsonOk({
        ...WireFixtures.importLeftOut(toFix: importToFix, skipped: importSkipped),
        'added': [for (final s in added) WireFixtures.student(s)],
      }, 201);
    }

    if (method == 'POST' && path == '/students/approve') {
      final ids = (body['studentIds'] as List).cast<num>().map((n) => n.toInt()).toList();
      approveCalls.add(ids);
      return _jsonOk({'results': [for (final id in ids) _approveOneOfSeveral(a, id)]});
    }

    if (_approvePath.firstMatch(path) case final m? when method == 'POST') {
      return _approve(a, int.parse(m.group(1)!));
    }

    if (_loginPath.firstMatch(path) case final m? when method == 'POST') {
      final id = int.parse(m.group(1)!);
      final row = _ownStudent(a, id);
      if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      final password = 'again${id}pass';
      studentPasswords[id] = password;
      final sendBy = (body['sendBy'] as List?)?.cast<String>() ?? loginChannels;
      loginSendBy.add(sendBy);
      return _jsonOk({'login': WireFixtures.studentLogin('AB${10000 + id}', password, sent: _loginSent(row, sendBy))});
    }

    if (_sumsPath.firstMatch(path) case final m? when method == 'GET') {
      final row = _ownStudent(a, int.parse(m.group(1)!));
      if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      return _jsonOk({'sums': WireFixtures.studentSums(row.sums)});
    }

    if (_archivePath.firstMatch(path) case final m? when method == 'POST') {
      final row = _ownStudent(a, int.parse(m.group(1)!));
      if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      row.archive(m.group(2) == 'archive' ? DateTime.utc(2026, 12, 20, 5) : null);
      return _jsonOk({'student': WireFixtures.studentDetail(row)});
    }

    if (_studentPath.firstMatch(path) case final m?) {
      final id = int.parse(m.group(1)!);
      final row = _ownStudent(a, id);
      if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');

      if (method == 'GET') {
        return _jsonOk(WireFixtures.studentPage(row, loginChannels: loginChannels));
      }

      if (method == 'PUT') {
        final s = row.student;
        row
          ..student = Student(
            id: s.id,
            name: (body['name'] as String? ?? '').trim(),
            level: s.level,
            levelName: s.levelName,
            status: s.status,
            statusWords: s.statusWords,
            rollNo: s.rollNo,
          )
          ..fatherName = body['fatherName'] as String? ?? ''
          ..motherName = body['motherName'] as String? ?? ''
          ..parentPhone = body['parentPhone'] as String? ?? ''
          ..whatsapp = body['whatsapp'] as String? ?? ''
          ..email = body['email'] as String? ?? '';
        return _jsonOk({'student': WireFixtures.studentDetail(row)});
      }

      if (method == 'DELETE') {
        students.remove(row);
        return _jsonOk(const {});
      }
    }

    return null;
  }

  Map<String, dynamic> _approveOneOfSeveral(FakeAcademy a, int id) {
    final row = _ownStudent(a, id);
    if (row == null) return WireFixtures.notApproved(id, null, code: ApiErrorCodes.notFound, message: 'No such student.');
    if (approveRefusals[id] case final r?) {
      return WireFixtures.notApproved(id, row.student.name, code: r.code, message: r.message, offers: r.offers);
    }
    if (!row.student.waitingApproval) {
      final name = row.student.name;
      return WireFixtures.notApproved(id, name, code: 'ALREADY_APPROVED', message: '$name is already approved.');
    }
    row.student = fakeStudent(id, row.student.name, row.student.level);
    return WireFixtures.approvedOneOfSeveral(
      row.student,
      username: 'AB${10000 + id}',
      sent: _loginSent(row, loginChannels),
    );
  }

  List<Map<String, dynamic>> _loginSent(FakeStudent row, List<String> channels) => [
        for (final channel in channels)
          WireFixtures.loginSent(
            channel,
            channel == 'email' ? row.email : row.whatsapp,
            fails: loginFails[row.student.id]?.contains(channel) ?? false,
          ),
      ];

  http.Response _approve(FakeAcademy a, int id) {
    final row = _ownStudent(a, id);
    if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
    final password = 'pass${id}word';
    studentPasswords[id] = password;
    row.student = fakeStudent(id, row.student.name, row.student.level);
    return _jsonOk(WireFixtures.savedStudent(
      row.student,
      username: 'AB${10000 + id}',
      password: password,
      sent: _loginSent(row, loginChannels),
    ));
  }
}
