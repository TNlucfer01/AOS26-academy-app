// AOS26: assessment, results, end-time, and roster handlers for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeAssessments on _FakeApiBase {
  // ---- Assessments (#16) ---------------------------------------------------

  Assessment _assessment(FakeAssessment a, {bool full = false}) {
    final picked = [
      for (final s in students)
        if (a.studentIds.contains(s.student.id))
          AssessmentStudent(id: s.student.id, name: s.student.name, level: s.student.level, levelName: s.student.levelName),
    ];
    // Once sent, the server's levels are those set at Send (#20).
    final levels = (a.status == 'draft' ? {for (final s in picked) s.level} : _paperLevels(a)).toList()..sort();
    return Assessment(
      id: a.id,
      name: a.name,
      status: a.status,
      statusWords: a.statusWords,
      timeLimitMinutes: a.timeLimitMinutes,
      levels: levels,
      levelNames: [for (final l in levels) levelNameOf(l)],
      endsAt: a.endsAt,
      studentCount: a.studentIds.length,
      tookCount: a.tookCount,
      countsByLevel: full ? a.countsByLevel : const {},
      students: full ? picked : const [],
    );
  }

  @override
  Future<Result<List<Assessment>>> getAssessments() async {
    _tickAssessments();
    switch (signedIn()) {
      case Ok(:final value):
        const order = {'sent': 0, 'draft': 1, 'closed': 2};
        final mine = assessments.where((a) => a.academyId == value.id).toList()
          ..sort((x, y) => order[x.status]!.compareTo(order[y.status]!));
        return Result.ok([for (final a in mine) _assessment(a)]);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<AssessmentForm>> getAssessmentForm() async {
    switch (signedIn()) {
      case Ok(:final value):
        return Result.ok(AssessmentForm(
          creditsLeft: value.creditsLeft,
          students: [
            for (final s in students)
              if (s.academyId == value.id && !s.student.waitingApproval)
                AssessmentStudent(
                  id: s.student.id,
                  name: s.student.name,
                  level: s.student.level,
                  levelName: s.student.levelName,
                ),
          ],
          levels: levelMixes,
          levelChoices: [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<Assessment>> getAssessment(int id) async {
    _tickAssessments();
    switch (signedIn()) {
      case Ok(:final value):
        final a = assessments.where((a) => a.id == id && a.academyId == value.id).firstOrNull;
        if (a == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
        }
        return Result.ok(_assessment(a, full: true));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Every draft saved (#16), in order.
  final List<AssessmentDraft> savedDrafts = [];

  Future<Result<Assessment>> _saveDraft(AssessmentDraft d, int? id) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (d.name.trim().isEmpty) {
      return const Result.failure(
        ApiException(status: 400, code: 'INVALID', message: 'Give the assessment a name.', field: 'name'),
      );
    }
    for (final e in d.countsByLevel.entries) {
      final mix = levelMixes.firstWhere((m) => m.level == e.key);
      for (final (type, n) in [
        (QuestionTypes.multiply, e.value.multiply),
        (QuestionTypes.divide, e.value.divide),
      ]) {
        if (n > 0 && !mix.types.contains(type)) {
          return Result.failure(ApiException(
            status: 400,
            code: 'INVALID',
            message: '${mix.levelName} has no $type questions.',
            field: 'countsByLevel.${e.key}.$type',
          ));
        }
      }
    }
    if (a.standing == 'expired') return Result.failure(_notActive('make assessments'));
    savedDrafts.add(d);
    final FakeAssessment row;
    if (id == null) {
      row = FakeAssessment(id: 100 + assessments.length, academyId: a.id, name: d.name);
      assessments.add(row);
    } else {
      final found = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      if (found == null) {
        return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
      }
      row = found;
    }
    row
      ..name = d.name
      ..timeLimitMinutes = d.timeLimitMinutes
      ..endsAt = d.endsAt
      ..studentIds = d.studentIds
      ..countsByLevel = d.countsByLevel;
    return Result.ok(_assessment(row, full: true));
  }

  /// Parents messaged at Send (#17): one line per student.
  final List<String> parentMessages = [];

  @override
  Future<Result<SendResult>> sendAssessment(int id) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
    if (t == null) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
    }
    if (a.standing == 'expired') return Result.failure(_notActive('send assessments'));
    if (t.status != 'draft') {
      return const Result.failure(
        ApiException(status: 409, code: 'NOT_DRAFT', message: 'This assessment has already been sent.'),
      );
    }
    final needed = t.studentIds.length;
    if (needed > a.creditsLeft) {
      final missing = needed - a.creditsLeft;
      return Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.creditsShort,
        message:
            'You need $needed credits and have ${a.creditsLeft}. Remove $missing ${missing == 1 ? 'student' : 'students'} or buy an add-on.',
        details: {
          'needed': needed,
          'have': a.creditsLeft,
          'missing': missing,
          'offers': ['remove_students', 'buy_addon'],
        },
      ));
    }
    a.creditsLeft -= needed; // held
    t.status = 'sent';
    _paperLevels(t);
    for (final s in students.where((s) => t.studentIds.contains(s.student.id))) {
      parentMessages.add('${s.student.name}: ${t.name}');
    }
    return Result.ok(SendResult(assessment: _assessment(t), creditsHeld: needed, messagesSent: needed));
  }

  @override
  Future<Result<AssessmentResults>> getAssessmentResults(int id) async {
    _tickAssessments();
    switch (signedIn()) {
      case Ok(:final value):
        final t = assessments.where((x) => x.id == id && x.academyId == value.id).firstOrNull;
        if (t == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
        }
        final picked = students.where((s) => t.studentIds.contains(s.student.id)).toList();
        final took = picked.where((s) => t.results.containsKey(s.student.id)).toList();
        final levels = {for (final s in took) s.student.level}.toList()..sort();
        final groups = <LevelResults>[];
        for (final l in levels) {
          final rows = took.where((s) => s.student.level == l).toList()
            ..sort((a, b) {
              final x = t.results[a.student.id]!, y = t.results[b.student.id]!;
              return y.score != x.score ? y.score - x.score : x.seconds - y.seconds;
            });
          groups.add(LevelResults(level: l, levelName: levelNameOf(l), rows: [
            for (final (i, s) in rows.indexed)
              ResultRow(
                rank: i + 1,
                studentId: s.student.id,
                name: s.student.name,
                marksWords: '${t.results[s.student.id]!.score}/${t.results[s.student.id]!.outOf}',
                timeTakenSeconds: t.results[s.student.id]!.seconds,
              ),
          ]));
        }
        final scores = [for (final s in took) t.results[s.student.id]!.score];
        return Result.ok(AssessmentResults(
          id: t.id,
          name: t.name,
          status: t.status,
          statusWords: t.statusWords,
          endsAt: t.endsAt,
          took: took.length,
          assigned: picked.length,
          average: scores.isEmpty ? null : scores.reduce((a, b) => a + b) / scores.length,
          levels: groups,
          notTaken: [
            for (final s in picked)
              if (!t.results.containsKey(s.student.id))
                NotTaken(
                  studentId: s.student.id,
                  name: s.student.name,
                  levelName: s.student.levelName,
                  started: t.started.containsKey(s.student.id),
                ),
          ],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Parents reminded (#18), by student id.
  final List<int> reminded = [];

  @override
  Future<Result<int>> remindNotTaken(int id) async {
    switch (await getAssessmentResults(id)) {
      case Ok(:final value):
        if (!value.running) {
          return const Result.failure(ApiException(
            status: 409,
            code: 'NOT_RUNNING',
            message: 'This assessment has closed, so there is nothing to remind.',
          ));
        }
        reminded.addAll(value.notTaken.map((n) => n.studentId));
        return Result.ok(value.notTaken.length);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  // ---- End time, Close early and auto-submit (#19) -------------------------

  /// Like the server's assessment clock: closes every running assessment
  /// whose end time has come, and hands in each started paper whose minutes
  /// are up (the end time does not cut them short). Does nothing while the
  /// clock is off.
  void _tickAssessments() {
    final now = clock?.call();
    if (now == null) return;
    for (final t in assessments) {
      if (t.status == 'sent' && t.endsAt != null && !t.endsAt!.isAfter(now)) _close(t);
      for (final e in t.started.entries.toList()) {
        if (!e.value.at.add(Duration(minutes: t.timeLimitMinutes)).isAfter(now)) {
          t.results[e.key] = (score: e.value.score, outOf: e.value.outOf, seconds: t.timeLimitMinutes * 60);
          t.started.remove(e.key);
        }
      }
    }
  }

  /// Closes [t]: the credits of students who never started come back.
  int _close(FakeAssessment t) {
    final notStarted =
        t.studentIds.where((id) => !t.results.containsKey(id) && !t.started.containsKey(id)).length;
    academies.firstWhere((a) => a.id == t.academyId).creditsLeft += notStarted;
    t.status = 'closed';
    return notStarted;
  }

  /// The signed-in academy's running assessment [id], or why not.
  Result<FakeAssessment> _running(int id) {
    switch (signedIn()) {
      case Ok(:final value):
        final t = assessments.where((x) => x.id == id && x.academyId == value.id).firstOrNull;
        if (t == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such assessment.'));
        }
        if (t.status != 'sent') {
          return Result.failure(ApiException(
            status: 409,
            code: 'NOT_RUNNING',
            message: t.status == 'draft' ? 'Send the assessment first.' : 'This assessment has already closed.',
          ));
        }
        return Result.ok(t);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<CloseResult>> closeAssessment(int id) async {
    _tickAssessments();
    switch (_running(id)) {
      case Ok(:final value):
        final back = _close(value);
        return Result.ok(CloseResult(assessment: _assessment(value), creditsReturned: back));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<Assessment>> moveEndTime(int id, DateTime endsAt) async {
    _tickAssessments();
    switch (_running(id)) {
      case Ok(:final value):
        if (!endsAt.isAfter(clock?.call() ?? DateTime.now())) {
          return const Result.failure(ApiException(
            status: 400,
            code: 'INVALID',
            message: 'The end time has to be in the future.',
            field: 'endsAt',
          ));
        }
        value.endsAt = endsAt.toUtc();
        return Result.ok(_assessment(value));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  // ---- Add or remove students after Send (#20) -----------------------------

  /// The levels [t] has questions for. The server copies them per level at
  /// Send; here they are the levels of its students then, kept from then on.
  Set<int> _paperLevels(FakeAssessment t) => t.paperLevels ??= {
        for (final s in students)
          if (t.studentIds.contains(s.student.id)) s.student.level,
      };

  @override
  Future<Result<int>> addAssessmentStudents(int id, List<int> studentIds) async {
    _tickAssessments();
    final FakeAssessment t;
    switch (_running(id)) {
      case Ok(:final value):
        t = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final a = academies.firstWhere((x) => x.id == t.academyId);
    if (a.standing == 'expired') return Result.failure(_notActive('send assessments'));
    final ids = studentIds.toSet().toList();
    final picked = [
      for (final s in students)
        if (ids.contains(s.student.id) && s.academyId == a.id && !s.student.waitingApproval) s,
    ];
    if (ids.isEmpty || picked.length != ids.length) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'INVALID',
        message: 'Pick active students of your academy.',
        field: 'studentIds',
      ));
    }
    if (ids.any(t.studentIds.contains)) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'INVALID',
        message: 'A picked student is already in it.',
        field: 'studentIds',
      ));
    }
    final papers = _paperLevels(t);
    final outside = picked.where((s) => !papers.contains(s.student.level)).firstOrNull;
    if (outside != null) {
      return Result.failure(ApiException(
        status: 409,
        code: 'LEVEL_WITHOUT_QUESTIONS',
        message: '${outside.student.name} is in ${outside.student.levelName}, which has no questions in ${t.name}. '
            'Only students in ${[for (final l in papers.toList()..sort()) levelNameOf(l)].join(', ')} can be added.',
        field: 'studentIds',
      ));
    }
    final needed = ids.length;
    if (needed > a.creditsLeft) {
      final missing = needed - a.creditsLeft;
      return Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.creditsShort,
        message:
            'You need $needed credits and have ${a.creditsLeft}. Remove $missing ${missing == 1 ? 'student' : 'students'} or buy an add-on.',
        details: {'needed': needed, 'have': a.creditsLeft, 'missing': missing},
      ));
    }
    a.creditsLeft -= needed; // held
    t.studentIds = [...t.studentIds, ...ids];
    for (final s in picked) {
      parentMessages.add('${s.student.name}: ${t.name}');
    }
    return Result.ok(needed);
  }

  @override
  Future<Result<int>> removeAssessmentStudent(int id, int studentId) async {
    _tickAssessments();
    final FakeAssessment t;
    switch (_running(id)) {
      case Ok(:final value):
        t = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (!t.studentIds.contains(studentId)) {
      return const Result.failure(
        ApiException(status: 404, code: 'NOT_FOUND', message: 'This student is not in the assessment.'),
      );
    }
    if (t.results.containsKey(studentId) || t.started.containsKey(studentId)) {
      return const Result.failure(ApiException(
        status: 409,
        code: 'ALREADY_STARTED',
        message: 'This student has started, so they can no longer be removed.',
      ));
    }
    t.studentIds = [...t.studentIds]..remove(studentId);
    academies.firstWhere((x) => x.id == t.academyId).creditsLeft += 1;
    return const Result.ok(1);
  }

  @override
  Future<Result<Assessment>> createAssessmentDraft(AssessmentDraft draft) => _saveDraft(draft, null);

  @override
  Future<Result<Assessment>> updateAssessmentDraft(int id, AssessmentDraft draft) => _saveDraft(draft, id);
}
