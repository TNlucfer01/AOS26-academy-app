// AOS26: student domain JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeStudents on _FakeApiBase {
  static final _studentPath = RegExp(r'^/students/(\d+)$');
  static final _approvePath = RegExp(r'^/students/(\d+)/approve$');
  static final _loginPath = RegExp(r'^/students/(\d+)/login$');
  static final _archivePath = RegExp(r'^/students/(\d+)/(archive|unarchive)$');

  /// The filters the Students list asked with, in order.
  final List<StudentFilter> studentQueries = [];

  /// Every Change level sent (#12), in order.
  final List<({List<int> studentIds, int toLevel, String reason})> levelChanges = [];

  /// The passwords handed out by Add and send login and Approve, by student id.
  final Map<int, String> studentPasswords = {};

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
      final required = {
        'name': body['name'] as String? ?? '',
        'fatherName': body['fatherName'] as String? ?? '',
        'motherName': body['motherName'] as String? ?? '',
        'parentPhone': body['parentPhone'] as String? ?? '',
        'whatsapp': body['whatsapp'] as String? ?? '',
        'email': body['email'] as String? ?? '',
      };
      for (final MapEntry(:key, :value) in required.entries) {
        if (value.trim().isEmpty) return _jsonError(400, ApiErrorCodes.required, 'Fill this in.', field: key);
      }
      final level = (body['level'] as num?)?.toInt() ?? -1;
      if (level < 0 || level > 8) return _jsonError(400, ApiErrorCodes.required, 'Choose a level.', field: 'level');
      if (a.standing == 'expired') return _notActive('add students');
      if (_placesUsed(a) >= a.studentLimit) {
        return _jsonError(
          409,
          ApiErrorCodes.studentLimit,
          'You have used all your student places. Buy an add-on or change your package to add more.',
          details: const {
            'offers': ['buy_addon', 'change_package'],
          },
        );
      }
      final id = 100 + students.length;
      final added = fakeStudent(id, required['name']!.trim(), level, waiting: true);
      students.add(FakeStudent(a.id, added));
      if (body['approve'] != true) return _jsonOk(WireFixtures.savedStudent(added));
      return _approve(a, id);
    }

    if (method == 'POST' && path == '/students/level') {
      final studentIds = ((body['studentIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final toLevel = (body['toLevel'] as num?)?.toInt() ?? -1;
      final reason = body['reason'] as String? ?? '';
      if (toLevel < 0 || toLevel > 8) return _jsonError(400, ApiErrorCodes.invalid, 'Choose the new level.', field: 'toLevel');
      if (reason.trim().isEmpty) {
        return _jsonError(400, ApiErrorCodes.required, 'Say why the level changes.', field: 'reason');
      }
      if (a.standing == 'expired') return _notActive('change levels');
      final rows = students.where((s) => s.academyId == a.id && studentIds.contains(s.student.id)).toList();
      if (rows.length != studentIds.toSet().length) {
        return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      }
      levelChanges.add((studentIds: studentIds, toLevel: toLevel, reason: reason));
      var changed = 0;
      for (final row in rows.where((r) => r.student.level != toLevel)) {
        final s = row.student;
        row.levelHistory.insert(
          0,
          LevelChange(
            fromLevelName: s.levelName,
            toLevelName: levelNameOf(toLevel),
            changedAt: DateTime(2027, 1, 12),
            note: reason,
          ),
        );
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
      return _jsonOk({'changed': changed});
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
      return _jsonOk({'login': WireFixtures.studentLogin('AB${10000 + id}', password, email: row.email)});
    }

    if (_archivePath.firstMatch(path) case final m? when method == 'POST') {
      final row = _ownStudent(a, int.parse(m.group(1)!));
      if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      if (m.group(2) == 'archive') {
        if (row.archiveRefusal case final reason?) return _jsonError(409, 'STUDENT_IN_PROGRESS', reason);
        row.archive(DateTime.utc(2026, 12, 20, 5));
      } else {
        if (_unarchiveRefusal(a, row) case final reason?) {
          return _jsonError(
            409,
            ApiErrorCodes.studentLimit,
            reason,
            details: const {
              'offers': ['buy_addon', 'change_package'],
            },
          );
        }
        row.archive(null);
      }
      return _jsonOk({'student': WireFixtures.studentDetail(row)});
    }

    if (_studentPath.firstMatch(path) case final m?) {
      final id = int.parse(m.group(1)!);
      final row = _ownStudent(a, id);
      if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');

      if (method == 'GET') {
        return _jsonOk(WireFixtures.studentPage(row, unarchiveRefusal: _unarchiveRefusal(a, row)));
      }

      if (method == 'PUT') {
        final email = body['email'] as String? ?? '';
        if (email.trim().isEmpty || !email.contains('@')) {
          return _jsonError(400, ApiErrorCodes.invalid, 'Enter a valid email.', field: 'email');
        }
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
          ..email = email;
        return _jsonOk({'student': WireFixtures.studentDetail(row)});
      }

      if (method == 'DELETE') {
        final confirmName = body['confirmName'] as String? ?? '';
        if (confirmName.trim() != row.student.name) {
          return _jsonError(400, ApiErrorCodes.nameMismatch, 'Type the name exactly.', field: 'confirmName');
        }
        if (row.deleteBlockedReason != null) {
          return _jsonError(409, ApiErrorCodes.studentHasHistory, row.deleteBlockedReason!);
        }
        students.remove(row);
        return _jsonOk(const {});
      }
    }

    return null;
  }

  /// Places in the student limit: every student but an Archived one (AD-21).
  int _placesUsed(FakeAcademy a) => students.where((s) => s.academyId == a.id && !s.student.archived).length;

  /// The server's canUnarchive refusal (student.lifecycle.js), or null.
  String? _unarchiveRefusal(FakeAcademy a, FakeStudent row) {
    if (!row.student.archived) return 'This student is not archived.';
    final used = _placesUsed(a);
    if (used >= a.studentLimit) {
      return "You're at $used of ${a.studentLimit} students. Archive someone or buy an add-on first.";
    }
    return null;
  }

  http.Response _approve(FakeAcademy a, int id) {
    final row = _ownStudent(a, id);
    if (row == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
    if (a.standing == 'expired') return _notActive('approve students');
    final password = 'pass${id}word';
    studentPasswords[id] = password;
    row.student = fakeStudent(id, row.student.name, row.student.level);
    return _jsonOk(WireFixtures.savedStudent(row.student, username: 'AB${10000 + id}', password: password));
  }
}
