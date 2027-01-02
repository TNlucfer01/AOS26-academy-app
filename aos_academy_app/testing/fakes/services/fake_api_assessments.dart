// AOS26: assessment, results, end-time, and roster JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeAssessments on _FakeApiBase {
  static final _assessmentPath = RegExp(r'^/assessments/(\d+)$');
  static final _sendPath = RegExp(r'^/assessments/(\d+)/send$');
  static final _resultsPath = RegExp(r'^/assessments/(\d+)/results$');
  static final _remindPath = RegExp(r'^/assessments/(\d+)/remind$');
  static final _closePath = RegExp(r'^/assessments/(\d+)/close$');
  static final _endTimePath = RegExp(r'^/assessments/(\d+)/end-time$');
  static final _studentsPath = RegExp(r'^/assessments/(\d+)/students$');
  static final _removeStudentPath = RegExp(r'^/assessments/(\d+)/students/(\d+)$');
  static final _attemptPath = RegExp(r'^/attempts/(\d+)$');

  /// Attempt review payloads by attempt id (#82).
  final Map<int, ({int academyId, Map<String, dynamic> payload})> attemptReviews = {};

  /// How many times the Assessments list was read.
  int assessmentsListCalls = 0;

  /// The name for the next test (AD-40); null answers like an older server.
  String? suggestedTestName;

  /// Every draft saved (#16), in order.
  final List<AssessmentDraft> savedDrafts = [];

  /// Parents messaged at Send (#17): one line per student.
  final List<String> parentMessages = [];

  /// False when none of the messages of a Send went out.
  bool messagesGo = true;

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

  FakeAssessment? _ownAssessment(FakeAcademy a, int id) =>
      assessments.where((x) => x.id == id && x.academyId == a.id).firstOrNull;

  http.Response _noAssessment() => _jsonError(404, ApiErrorCodes.notFound, 'No such assessment.');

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
    savedDrafts.add(draft);
    final FakeAssessment row;
    if (id == null) {
      row = FakeAssessment(id: 100 + assessments.length, academyId: a.id, name: draft.name);
      assessments.add(row);
    } else {
      final found = _ownAssessment(a, id);
      if (found == null) return _noAssessment();
      row = found;
    }
    row
      ..name = draft.name
      ..timeLimitMinutes = draft.timeLimitMinutes
      ..endsAt = draft.endsAt
      ..studentIds = draft.studentIds
      ..countsByLevel = draft.countsByLevel;
    // The answer to a save names no students, only opening one does.
    return _jsonOk({'assessment': _assessmentJson(row, full: true)..remove('students')});
  }

  Map<String, dynamic> _resultsJson(FakeAssessment t) => WireFixtures.assessmentResults(
        t,
        [for (final s in students) if (t.studentIds.contains(s.student.id)) s.student],
      );

  http.Response? _routeAssessments(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/assessments') {
      assessmentsListCalls++;
      const order = {AssessmentStatus.sent: 0, AssessmentStatus.draft: 1, AssessmentStatus.closed: 2};
      final mine = assessments.where((x) => x.academyId == a.id).toList()
        ..sort((x, y) => order[x.status]!.compareTo(order[y.status]!));
      return _jsonOk({
        'assessments': [for (final x in mine) _assessmentJson(x)],
        if (sendAssessmentCounts)
          'statusChoices': [
            for (final (value, words) in [('sent', 'Running'), ('draft', 'Drafts'), ('closed', 'Ended')])
              {'value': value, 'words': words, 'count': mine.where((x) => x.status.wire == value).length},
          ],
      });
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
          suggestedName: suggestedTestName,
        ),
      );
    }

    if (method == 'POST' && path == '/assessments') {
      return _saveDraft(a, body, null);
    }

    if (_assessmentPath.firstMatch(path) case final m?) {
      final id = int.parse(m.group(1)!);
      if (method == 'GET') {
        final t = _ownAssessment(a, id);
        if (t == null) return _noAssessment();
        return _jsonOk({'assessment': _assessmentJson(t, full: true)});
      }
      if (method == 'PUT') return _saveDraft(a, body, id);
    }

    if (_sendPath.firstMatch(path) case final m? when method == 'POST') {
      final id = int.parse(m.group(1)!);
      final t = _ownAssessment(a, id);
      if (t == null) return _noAssessment();
      final needed = t.studentIds.length;
      a.creditsLeft -= needed;
      t.status = AssessmentStatus.sent;
      _paperLevels(t);
      for (final s in students.where((s) => t.studentIds.contains(s.student.id))) {
        parentMessages.add('${s.student.name}: ${t.name}');
      }
      return _jsonOk({
        ...WireFixtures.sendResult(_assessmentJson(t), needed),
        if (!messagesGo) 'messages': {'sent': 0, 'failed': needed},
      });
    }

    if (_resultsPath.firstMatch(path) case final m? when method == 'GET') {
      final id = int.parse(m.group(1)!);
      final t = _ownAssessment(a, id);
      if (t == null) return _noAssessment();
      return _jsonOk(_resultsJson(t));
    }

    if (_remindPath.firstMatch(path) case final m? when method == 'POST') {
      final id = int.parse(m.group(1)!);
      final t = _ownAssessment(a, id);
      if (t == null) return _noAssessment();
      final waitingIds = [
        for (final s in students)
          if (t.studentIds.contains(s.student.id) && !t.results.containsKey(s.student.id)) s.student.id,
      ];
      reminded.addAll(waitingIds);
      // Remind goes in-app to each family still waiting (#98).
      return _jsonOk({'reminded': waitingIds.length, 'messages': {'sent': waitingIds.length, 'failed': 0}});
    }

    if (_closePath.firstMatch(path) case final m? when method == 'POST') {
      final t = _ownAssessment(a, int.parse(m.group(1)!));
      if (t == null) return _noAssessment();
      final back = _close(t);
      return _jsonOk({'assessment': _assessmentJson(t), 'creditsReturned': back});
    }

    if (_endTimePath.firstMatch(path) case final m? when method == 'POST') {
      final t = _ownAssessment(a, int.parse(m.group(1)!));
      if (t == null) return _noAssessment();
      t.endsAt = DateTime.parse(body['endsAt'] as String).toUtc();
      return _jsonOk({'assessment': _assessmentJson(t)});
    }

    if (_studentsPath.firstMatch(path) case final m? when method == 'POST') {
      final t = _ownAssessment(a, int.parse(m.group(1)!));
      if (t == null) return _noAssessment();
      final ids = (body['studentIds'] as List).cast<num>().map((n) => n.toInt()).toList();
      a.creditsLeft -= ids.length;
      t.studentIds = [...t.studentIds, ...ids];
      for (final s in students.where((s) => ids.contains(s.student.id))) {
        parentMessages.add('${s.student.name}: ${t.name}');
      }
      return _jsonOk({
        'assessment': _assessmentJson(t),
        'added': ids.length,
        'messages': {'sent': ids.length, 'failed': 0},
      });
    }

    if (_removeStudentPath.firstMatch(path) case final m? when method == 'DELETE') {
      final t = _ownAssessment(a, int.parse(m.group(1)!));
      if (t == null) return _noAssessment();
      final studentId = int.parse(m.group(2)!);
      t.studentIds = [...t.studentIds]..remove(studentId);
      a.creditsLeft += 1;
      return _jsonOk({'assessment': _assessmentJson(t), 'creditsReturned': 1});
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
