// AOS26: student domain JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeStudents on _FakeApiBase {
  static final _studentPath = RegExp(r'^/students/(\d+)$');
  static final _approvePath = RegExp(r'^/students/(\d+)/approve$');
  static final _loginPath = RegExp(r'^/students/(\d+)/login$');

  /// The filters the Students list asked with, in order.
  final List<StudentFilter> studentQueries = [];

  /// Every Change level sent (#12), in order.
  final List<({List<int> studentIds, int toLevel, String reason})> levelChanges = [];

  /// The passwords handed out by Add and send login and Approve, by student id.
  final Map<int, String> studentPasswords = {};

  Map<String, dynamic> _studentJson(Student s) => {
        'id': s.id,
        'name': s.name,
        'level': s.level,
        'levelName': s.levelName,
        'status': s.status,
        'statusWords': s.statusWords,
        'rollNo': s.rollNo,
      };

  Map<String, dynamic> _studentDetailJson(FakeStudent row) => {
        ..._studentJson(row.student),
        'fatherName': row.fatherName,
        'motherName': row.motherName,
        'parentPhone': row.parentPhone,
        'whatsapp': row.whatsapp,
        'email': row.email,
        'username': 'AB${10000 + row.student.id}',
        'hasLogin': !row.student.waitingApproval,
      };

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
      final rows = [
        for (final s in students)
          if (s.academyId == a.id &&
              (search.isEmpty || s.student.name.toLowerCase().contains(search)) &&
              (filter.level == null || s.student.level == filter.level) &&
              (filter.status == null || s.student.status == filter.status))
            _studentJson(s.student),
      ];
      return _jsonOk({
        'students': rows,
        'total': rows.length,
        'statusChoices': [
          for (final c in studentStatusChoices) {'value': c.value, 'words': c.words},
        ],
        'levelChoices': [
          for (final c in levelChoices) {'value': c.value, 'words': c.words},
        ],
      });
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
        if (value.trim().isEmpty) return _jsonError(400, 'REQUIRED', 'Fill this in.', field: key);
      }
      final level = (body['level'] as num?)?.toInt() ?? -1;
      if (level < 0 || level > 8) return _jsonError(400, 'REQUIRED', 'Choose a level.', field: 'level');
      if (a.standing == 'expired') return _notActive('add students');
      if (students.where((s) => s.academyId == a.id).length >= a.studentLimit) {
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
      if (body['approve'] != true) return _jsonOk({'student': _studentJson(added)});
      return _approve(a, id);
    }

    if (method == 'POST' && path == '/students/level') {
      final studentIds = ((body['studentIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final toLevel = (body['toLevel'] as num?)?.toInt() ?? -1;
      final reason = body['reason'] as String? ?? '';
      if (toLevel < 0 || toLevel > 8) return _jsonError(400, 'INVALID', 'Choose the new level.', field: 'toLevel');
      if (reason.trim().isEmpty) {
        return _jsonError(400, 'REQUIRED', 'Say why the level changes.', field: 'reason');
      }
      if (a.standing == 'expired') return _notActive('change levels');
      final rows = students.where((s) => s.academyId == a.id && studentIds.contains(s.student.id)).toList();
      if (rows.length != studentIds.toSet().length) {
        return _jsonError(404, 'NOT_FOUND', 'No such student.');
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
      if (row == null) return _jsonError(404, 'NOT_FOUND', 'No such student.');
      final password = 'again${id}pass';
      studentPasswords[id] = password;
      return _jsonOk({
        'login': {
          'username': 'AB${10000 + id}',
          'password': password,
          'sent': [
            {'channel': 'email', 'to': row.email, 'status': 'sent'},
          ],
        },
      });
    }

    if (_studentPath.firstMatch(path) case final m?) {
      final id = int.parse(m.group(1)!);
      final row = _ownStudent(a, id);
      if (row == null) return _jsonError(404, 'NOT_FOUND', 'No such student.');

      if (method == 'GET') {
        return _jsonOk({
          'student': _studentDetailJson(row),
          'results': [
            for (final r in row.results)
              {
                'assessmentId': r.assessmentId,
                'name': r.name,
                'takenAt': r.takenAt.toUtc().toIso8601String(),
                'levelName': r.levelName,
                'score': r.score,
                'outOf': r.outOf,
                'accuracyPercent': r.accuracyPercent,
                'timeTakenSeconds': r.timeTakenSeconds,
                'autoSubmitted': r.autoSubmitted,
              },
          ],
          'certificates': [
            for (final c in row.certificates)
              {
                'id': c.id,
                'title': c.title,
                'levelName': c.levelName,
                'rankInLevel': c.rankInLevel,
                'fileUrl': c.fileUrl,
                'createdAt': c.createdAt.toUtc().toIso8601String(),
              },
          ],
          'levelHistory': [
            for (final h in row.levelHistory)
              {
                'fromLevelName': h.fromLevelName,
                'toLevelName': h.toLevelName,
                'note': h.note,
                'changedAt': h.changedAt.toUtc().toIso8601String(),
              },
          ],
          'canDelete': {'ok': row.deleteBlockedReason == null, 'reason': row.deleteBlockedReason},
        });
      }

      if (method == 'PUT') {
        final email = body['email'] as String? ?? '';
        if (email.trim().isEmpty || !email.contains('@')) {
          return _jsonError(400, 'INVALID', 'Enter a valid email.', field: 'email');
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
        return _jsonOk({'student': _studentDetailJson(row)});
      }

      if (method == 'DELETE') {
        final confirmName = body['confirmName'] as String? ?? '';
        if (confirmName.trim() != row.student.name) {
          return _jsonError(400, 'NAME_MISMATCH', 'Type the name exactly.', field: 'confirmName');
        }
        if (row.deleteBlockedReason != null) {
          return _jsonError(409, 'STUDENT_HAS_HISTORY', row.deleteBlockedReason!);
        }
        students.remove(row);
        return _jsonOk(const {});
      }
    }

    return null;
  }

  http.Response _approve(FakeAcademy a, int id) {
    final row = _ownStudent(a, id);
    if (row == null) return _jsonError(404, 'NOT_FOUND', 'No such student.');
    if (a.standing == 'expired') return _notActive('approve students');
    final password = 'pass${id}word';
    studentPasswords[id] = password;
    row.student = fakeStudent(id, row.student.name, row.student.level);
    return _jsonOk({
      'student': _studentJson(row.student),
      'login': {
        'username': 'AB${10000 + id}',
        'password': password,
        'sent': const [
          {'channel': 'email', 'to': 'parent@test.local', 'status': 'sent'},
        ],
      },
    });
  }
}
