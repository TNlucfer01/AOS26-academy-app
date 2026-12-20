// AOS26: assessment, results, end-time, and roster JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeAssessments on _FakeApiBase {
  static final _assessmentPath = RegExp(r'^/assessments/(\d+)$');
  static final _sendPath = RegExp(r'^/assessments/(\d+)/send$');
  static final _resultsPath = RegExp(r'^/assessments/(\d+)/results$');
  static final _hardestQuestionPath = RegExp(r'^/assessments/(\d+)/hardest-questions/(\d+)/(\d+)$');
  static final _remindPath = RegExp(r'^/assessments/(\d+)/remind$');
  static final _closePath = RegExp(r'^/assessments/(\d+)/close$');
  static final _endTimePath = RegExp(r'^/assessments/(\d+)/end-time$');
  static final _studentsPath = RegExp(r'^/assessments/(\d+)/students$');
  static final _removeStudentPath = RegExp(r'^/assessments/(\d+)/students/(\d+)$');
  static final _attemptPath = RegExp(r'^/attempts/(\d+)$');

  /// Attempt review payloads by attempt id (#82).
  final Map<int, ({int academyId, Map<String, dynamic> payload})> attemptReviews = {};

  /// Every draft saved (#16), in order.
  final List<AssessmentDraft> savedDrafts = [];

  /// Parents messaged at Send (#17): one line per student.
  final List<String> parentMessages = [];

  /// Parents reminded (#18), by student id.
  final List<int> reminded = [];

  Map<String, dynamic> _assessmentJson(FakeAssessment a, {bool full = false}) {
    final picked = [
      for (final s in students)
        if (a.studentIds.contains(s.student.id)) s.student,
    ];
    final levels = (a.status == AssessmentStatus.draft ? {for (final s in picked) s.level} : _paperLevels(a)).toList()
      ..sort();
    return WireFixtures.assessment(a, pickedStudents: picked, levels: levels, full: full);
  }

  /// Like the server's assessment clock: closes every running assessment
  /// whose end time has come, and hands in each started paper whose minutes
  /// are up (the end time does not cut them short).
  void _tickAssessments() {
    final now = clock?.call();
    if (now == null) return;
    for (final t in assessments) {
      if (t.status == AssessmentStatus.sent && t.endsAt != null && !t.endsAt!.isAfter(now)) _close(t);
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
    final notStarted = t.studentIds.where((id) => !t.results.containsKey(id) && !t.started.containsKey(id)).length;
    academies.firstWhere((a) => a.id == t.academyId).creditsLeft += notStarted;
    t.status = AssessmentStatus.closed;
    return notStarted;
  }

  /// The levels [t] has questions for. Fixed at Send.
  Set<int> _paperLevels(FakeAssessment t) => t.paperLevels ??= {
        for (final s in students)
          if (t.studentIds.contains(s.student.id)) s.student.level,
      };

  (FakeAssessment?, http.Response?) _running(FakeAcademy a, int id) {
    final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
    if (t == null) return (null, _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.'));
    if (t.status != AssessmentStatus.sent) {
      return (
        null,
        _jsonError(
          409,
          ApiErrorCodes.notRunning,
          t.status == AssessmentStatus.draft ? 'Send the assessment first.' : 'This assessment has already closed.',
        ),
      );
    }
    return (t, null);
  }

  http.Response _creditsShortError(int needed, int have, {List<String>? offers}) {
    final missing = needed - have;
    return _jsonError(
      409,
      ApiErrorCodes.creditsShort,
      'You need $needed credits and have $have. Remove $missing ${missing == 1 ? 'student' : 'students'} or buy an add-on.',
      details: {
        'needed': needed,
        'have': have,
        'missing': missing,
        'offers': ?offers,
      },
    );
  }

  http.Response _saveDraft(FakeAcademy a, Map<String, dynamic> body, int? id) {
    final countsRaw = (body['countsByLevel'] as Map<String, dynamic>?) ?? const {};
    final draft = AssessmentDraft(
      name: body['name'] as String? ?? '',
      timeLimitMinutes: (body['timeLimitMinutes'] as num?)?.toInt() ?? 10,
      endsAt: DateTime.parse(body['endsAt'] as String),
      studentIds: ((body['studentIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList(),
      countsByLevel: {
        for (final e in countsRaw.entries)
          int.parse(e.key): QuestionCounts.fromJson(e.value as Map<String, dynamic>),
      },
    );
    if (draft.name.trim().isEmpty) {
      return _jsonError(400, ApiErrorCodes.invalid, 'Give the assessment a name.', field: 'name');
    }
    for (final e in draft.countsByLevel.entries) {
      final mix = levelMixes.firstWhere((m) => m.level == e.key);
      for (final (type, n) in [
        (QuestionTypes.multiply, e.value.multiply),
        (QuestionTypes.divide, e.value.divide),
      ]) {
        if (n > 0 && !mix.types.contains(type)) {
          return _jsonError(
            400,
            ApiErrorCodes.invalid,
            '${mix.levelName} has no $type questions.',
            field: 'countsByLevel.${e.key}.$type',
          );
        }
      }
    }
    if (a.standing == 'expired') return _notActive('make assessments');
    savedDrafts.add(draft);
    final FakeAssessment row;
    if (id == null) {
      row = FakeAssessment(id: 100 + assessments.length, academyId: a.id, name: draft.name);
      assessments.add(row);
    } else {
      final found = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      if (found == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.');
      row = found;
    }
    row
      ..name = draft.name
      ..timeLimitMinutes = draft.timeLimitMinutes
      ..endsAt = draft.endsAt
      ..studentIds = draft.studentIds
      ..countsByLevel = draft.countsByLevel;
    return _jsonOk({'assessment': _assessmentJson(row, full: true)});
  }

  Map<String, dynamic> _resultsJson(FakeAssessment t) => WireFixtures.assessmentResults(
        t,
        [for (final s in students) if (t.studentIds.contains(s.student.id)) s.student],
      );

  http.Response? _routeAssessments(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/assessments') {
      _tickAssessments();
      const order = {AssessmentStatus.sent: 0, AssessmentStatus.draft: 1, AssessmentStatus.closed: 2};
      final mine = assessments.where((x) => x.academyId == a.id).toList()
        ..sort((x, y) => order[x.status]!.compareTo(order[y.status]!));
      return _jsonOk({'assessments': [for (final x in mine) _assessmentJson(x)]});
    }

    if (method == 'GET' && path == '/assessments/new') {
      return _jsonOk(
        WireFixtures.assessmentForm(
          creditsLeft: a.creditsLeft,
          students: [
            for (final s in students)
              if (s.academyId == a.id && s.student.status == StudentStatus.active) s.student,
          ],
          levels: levelMixes,
        ),
      );
    }

    if (method == 'POST' && path == '/assessments') {
      return _saveDraft(a, body, null);
    }

    if (_assessmentPath.firstMatch(path) case final m?) {
      final id = int.parse(m.group(1)!);
      if (method == 'GET') {
        _tickAssessments();
        final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
        if (t == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.');
        return _jsonOk({'assessment': _assessmentJson(t, full: true)});
      }
      if (method == 'PUT') return _saveDraft(a, body, id);
    }

    if (_sendPath.firstMatch(path) case final m? when method == 'POST') {
      final id = int.parse(m.group(1)!);
      final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      if (t == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.');
      if (a.standing == 'expired') return _notActive('send assessments');
      if (t.status != AssessmentStatus.draft) {
        return _jsonError(409, ApiErrorCodes.notDraft, 'This assessment has already been sent.');
      }
      final needed = t.studentIds.length;
      if (needed > a.creditsLeft) {
        return _creditsShortError(needed, a.creditsLeft, offers: const ['remove_students', 'buy_addon']);
      }
      a.creditsLeft -= needed;
      t.status = AssessmentStatus.sent;
      _paperLevels(t);
      for (final s in students.where((s) => t.studentIds.contains(s.student.id))) {
        parentMessages.add('${s.student.name}: ${t.name}');
      }
      return _jsonOk(WireFixtures.sendResult(_assessmentJson(t), needed));
    }

    if (_resultsPath.firstMatch(path) case final m? when method == 'GET') {
      _tickAssessments();
      final id = int.parse(m.group(1)!);
      final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      if (t == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.');
      return _jsonOk(_resultsJson(t));
    }

    if (_hardestQuestionPath.firstMatch(path) case final m? when method == 'GET') {
      final id = int.parse(m.group(1)!);
      final level = int.parse(m.group(2)!);
      final position = int.parse(m.group(3)!);
      final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      final q = t?.hardestQuestions[level]?.where((x) => x.position == position).firstOrNull;
      if (t == null || q == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such question.');
      return _jsonOk(WireFixtures.hardestQuestionDetail(t, level, q));
    }

    if (_remindPath.firstMatch(path) case final m? when method == 'POST') {
      _tickAssessments();
      final id = int.parse(m.group(1)!);
      final t = assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;
      if (t == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.');
      if (t.status != AssessmentStatus.sent) {
        return _jsonError(409, ApiErrorCodes.notRunning, 'This assessment has closed, so there is nothing to remind.');
      }
      final waitingIds = [
        for (final s in students)
          if (t.studentIds.contains(s.student.id) && !t.results.containsKey(s.student.id)) s.student.id,
      ];
      reminded.addAll(waitingIds);
      // Remind goes in-app to each family still waiting (#98).
      return _jsonOk({'reminded': waitingIds.length, 'messages': {'sent': waitingIds.length, 'failed': 0}});
    }

    if (_closePath.firstMatch(path) case final m? when method == 'POST') {
      _tickAssessments();
      final (t, err) = _running(a, int.parse(m.group(1)!));
      if (err != null) return err;
      final back = _close(t!);
      return _jsonOk({'assessment': _assessmentJson(t), 'creditsReturned': back});
    }

    if (_endTimePath.firstMatch(path) case final m? when method == 'POST') {
      _tickAssessments();
      final (t, err) = _running(a, int.parse(m.group(1)!));
      if (err != null) return err;
      final endsAt = DateTime.parse(body['endsAt'] as String);
      if (!endsAt.isAfter(clock?.call() ?? DateTime.now())) {
        return _jsonError(400, ApiErrorCodes.invalid, 'The end time has to be in the future.', field: 'endsAt');
      }
      t!.endsAt = endsAt.toUtc();
      return _jsonOk({'assessment': _assessmentJson(t)});
    }

    if (_studentsPath.firstMatch(path) case final m? when method == 'POST') {
      _tickAssessments();
      final (t, err) = _running(a, int.parse(m.group(1)!));
      if (err != null) return err;
      if (a.standing == 'expired') return _notActive('send assessments');
      final studentIds = ((body['studentIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final ids = studentIds.toSet().toList();
      final picked = [
        for (final s in students)
          if (ids.contains(s.student.id) && s.academyId == a.id && s.student.status == StudentStatus.active) s,
      ];
      if (ids.isEmpty || picked.length != ids.length) {
        return _jsonError(400, ApiErrorCodes.invalid, 'Pick active students of your academy.', field: 'studentIds');
      }
      if (ids.any(t!.studentIds.contains)) {
        return _jsonError(400, ApiErrorCodes.invalid, 'A picked student is already in it.', field: 'studentIds');
      }
      final papers = _paperLevels(t);
      final outside = picked.where((s) => !papers.contains(s.student.level)).firstOrNull;
      if (outside != null) {
        return _jsonError(
          409,
          ApiErrorCodes.levelWithoutQuestions,
          '${outside.student.name} is in ${outside.student.levelName}, which has no questions in ${t.name}. '
          'Only students in ${[for (final l in papers.toList()..sort()) levelNameOf(l)].join(', ')} can be added.',
          field: 'studentIds',
        );
      }
      final needed = ids.length;
      if (needed > a.creditsLeft) {
        return _creditsShortError(needed, a.creditsLeft);
      }
      a.creditsLeft -= needed;
      t.studentIds = [...t.studentIds, ...ids];
      for (final s in picked) {
        parentMessages.add('${s.student.name}: ${t.name}');
      }
      return _jsonOk({'added': needed});
    }

    if (_removeStudentPath.firstMatch(path) case final m? when method == 'DELETE') {
      _tickAssessments();
      final (t, err) = _running(a, int.parse(m.group(1)!));
      if (err != null) return err;
      final studentId = int.parse(m.group(2)!);
      if (!t!.studentIds.contains(studentId)) {
        return _jsonError(404, ApiErrorCodes.notFound, 'This student is not in the assessment.');
      }
      if (t.results.containsKey(studentId) || t.started.containsKey(studentId)) {
        return _jsonError(
          409,
          ApiErrorCodes.alreadyStarted,
          'This student has started, so they can no longer be removed.',
        );
      }
      t.studentIds = [...t.studentIds]..remove(studentId);
      a.creditsLeft += 1;
      return _jsonOk({'creditsReturned': 1});
    }

    if (_attemptPath.firstMatch(path) case final m? when method == 'GET') {
      final attemptId = int.parse(m.group(1)!);
      final entry = attemptReviews[attemptId];
      if (entry == null || entry.academyId != a.id) {
        return _jsonError(404, ApiErrorCodes.notFound, 'No such attempt.');
      }
      return _jsonOk(entry.payload);
    }

    return null;
  }
}
