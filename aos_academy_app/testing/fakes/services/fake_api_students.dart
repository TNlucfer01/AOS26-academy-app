// AOS26: student domain handlers for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeStudents on _FakeApiBase {
  /// The filters the Students list asked with, in order.
  final List<StudentFilter> studentQueries = [];

  @override
  Future<Result<StudentList>> getStudents(StudentFilter filter) async {
    studentQueries.add(filter);
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final search = filter.search.trim().toLowerCase();
    final rows = [
      for (final s in students)
        if (s.academyId == a.id &&
            (search.isEmpty || s.student.name.toLowerCase().contains(search)) &&
            (filter.level == null || s.student.level == filter.level) &&
            (filter.status == null || s.student.status == filter.status))
          s.student,
    ];
    return Result.ok(
      StudentList(
        students: rows,
        total: rows.length,
        statusChoices: studentStatusChoices,
        levelChoices: levelChoices,
      ),
    );
  }

  @override
  Future<Result<StudentPage>> getStudent(int id) async {
    switch (signedIn()) {
      case Ok(:final value):
        final row = students.where((s) => s.academyId == value.id && s.student.id == id).firstOrNull;
        if (row == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'));
        }
        return Result.ok(StudentPage(
          detail: _detail(row),
          results: row.results,
          certificates: row.certificates,
          levelHistory: row.levelHistory,
          canDelete: DeleteDecision(ok: row.deleteBlockedReason == null, reason: row.deleteBlockedReason),
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  StudentDetail _detail(FakeStudent row) => StudentDetail(
        student: row.student,
        fatherName: row.fatherName,
        motherName: row.motherName,
        parentPhone: row.parentPhone,
        whatsapp: row.whatsapp,
        email: row.email,
        username: 'AB${10000 + row.student.id}',
        hasLogin: !row.student.waitingApproval,
      );

  /// The signed-in academy's student [id], or the failure the server sends.
  Result<FakeStudent> _ownStudent(int id) {
    switch (signedIn()) {
      case Ok(:final value):
        final row = students.where((s) => s.academyId == value.id && s.student.id == id).firstOrNull;
        return row == null
            ? const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'))
            : Result.ok(row);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<StudentDetail>> updateStudent(int id, NewStudent details) async {
    switch (_ownStudent(id)) {
      case Ok(:final value):
        if (details.email.trim().isEmpty || !details.email.contains('@')) {
          return const Result.failure(
            ApiException(status: 400, code: 'INVALID', message: 'Enter a valid email.', field: 'email'),
          );
        }
        final s = value.student;
        value
          ..student = Student(
            id: s.id,
            name: details.name.trim(),
            level: s.level,
            levelName: s.levelName,
            status: s.status,
            statusWords: s.statusWords,
            rollNo: s.rollNo,
          )
          ..fatherName = details.fatherName
          ..motherName = details.motherName
          ..parentPhone = details.parentPhone
          ..whatsapp = details.whatsapp
          ..email = details.email;
        return Result.ok(_detail(value));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<StudentLogin>> sendLoginAgain(int id) async {
    switch (_ownStudent(id)) {
      case Ok(:final value):
        final password = 'again${id}pass';
        studentPasswords[id] = password;
        return Result.ok(StudentLogin(
          username: 'AB${10000 + id}',
          password: password,
          sentTo: ['Email to ${value.email}'],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> deleteStudent(int id, {required String confirmName}) async {
    switch (_ownStudent(id)) {
      case Ok(:final value):
        if (confirmName.trim() != value.student.name) {
          return const Result.failure(
            ApiException(status: 400, code: 'NAME_MISMATCH', message: 'Type the name exactly.', field: 'confirmName'),
          );
        }
        if (value.deleteBlockedReason != null) {
          return Result.failure(
            ApiException(status: 409, code: 'STUDENT_HAS_HISTORY', message: value.deleteBlockedReason!),
          );
        }
        students.remove(value);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Every Change level sent (#12), in order.
  final List<({List<int> studentIds, int toLevel, String reason})> levelChanges = [];

  @override
  Future<Result<int>> changeLevel(List<int> studentIds, {required int toLevel, required String reason}) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (toLevel < 0 || toLevel > 8) {
      return const Result.failure(ApiException(status: 400, code: 'INVALID', message: 'Choose the new level.', field: 'toLevel'));
    }
    if (reason.trim().isEmpty) {
      return const Result.failure(
        ApiException(status: 400, code: 'REQUIRED', message: 'Say why the level changes.', field: 'reason'),
      );
    }
    if (a.standing == 'expired') return Result.failure(_notActive('change levels'));
    final rows = students.where((s) => s.academyId == a.id && studentIds.contains(s.student.id)).toList();
    if (rows.length != studentIds.toSet().length) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'));
    }
    levelChanges.add((studentIds: studentIds, toLevel: toLevel, reason: reason));
    var changed = 0;
    for (final row in rows.where((r) => r.student.level != toLevel)) {
      final s = row.student;
      row.levelHistory.insert(
        0,
        LevelChange(fromLevelName: s.levelName, toLevelName: levelNameOf(toLevel), changedAt: DateTime(2027, 1, 12), note: reason),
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
    return Result.ok(changed);
  }

  /// The passwords handed out by Add and send login and Approve, by student id.
  final Map<int, String> studentPasswords = {};

  @override
  Future<Result<SavedStudent>> addStudent(NewStudent student, {required bool approve}) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final required = {
      'name': student.name,
      'fatherName': student.fatherName,
      'motherName': student.motherName,
      'parentPhone': student.parentPhone,
      'whatsapp': student.whatsapp,
      'email': student.email,
    };
    for (final MapEntry(:key, :value) in required.entries) {
      if (value.trim().isEmpty) {
        return Result.failure(ApiException(status: 400, code: 'REQUIRED', message: 'Fill this in.', field: key));
      }
    }
    if (student.level < 0 || student.level > 8) {
      return const Result.failure(ApiException(status: 400, code: 'REQUIRED', message: 'Choose a level.', field: 'level'));
    }
    if (a.standing == 'expired') return Result.failure(_notActive('add students'));
    if (students.where((s) => s.academyId == a.id).length >= a.studentLimit) {
      return const Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.studentLimit,
        message: 'You have used all your student places. Buy an add-on or change your package to add more.',
        details: {'offers': ['buy_addon', 'change_package']},
      ));
    }
    final id = 100 + students.length;
    final added = fakeStudent(id, student.name.trim(), student.level, waiting: true);
    students.add(FakeStudent(a.id, added));
    if (!approve) return Result.ok(SavedStudent(student: added));
    return _approve(a, id);
  }

  @override
  Future<Result<SavedStudent>> approveStudent(int id) async {
    switch (signedIn()) {
      case Ok(:final value):
        return _approve(value, id);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  Result<SavedStudent> _approve(FakeAcademy a, int id) {
    final row = students.where((s) => s.academyId == a.id && s.student.id == id).firstOrNull;
    if (row == null) return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such student.'));
    if (a.standing == 'expired') return Result.failure(_notActive('approve students'));
    final password = 'pass${id}word';
    studentPasswords[id] = password;
    row.student = fakeStudent(id, row.student.name, row.student.level);
    return Result.ok(SavedStudent(
      student: row.student,
      login: StudentLogin(username: 'AB${10000 + id}', password: password, sentTo: const ['Email to parent@test.local']),
    ));
  }
}
