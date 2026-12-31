// AOS26: Promote tab JSON routes for FakeApiClient (#21). Marks are the
// average accuracy of the tests counted. Refusals are scripted with `refuse`.

part of 'fake_api_client.dart';

/// A message sent to a family, as the fake server keeps it. Defaults to an
/// in-app message, as Assessment sent and Remind go since #98.
class FakeFamilyMessage {
  FakeFamilyMessage({
    required this.id,
    required this.academyId,
    required this.studentName,
    required this.triggerWords,
    this.studentId = 0,
    int? sendId,
    this.trigger = 'assessment_sent',
    this.channel = 'in_app',
    String? recipient,
    this.about,
    this.status = 'sent',
    this.seenAt,
    this.error,
    this.subject,
    this.text,
    DateTime? createdAt,
  })  : recipient = recipient ?? (channel == 'in_app' ? 'Student app' : '+919876543210'),
        sendId = sendId ?? id,
        createdAt = createdAt ?? DateTime.utc(2026, 12, 10, 5);

  final int id;

  /// The same for every family one send went to.
  final int sendId;
  final int academyId;
  final int studentId;
  final String studentName;
  final String trigger;
  final String triggerWords;
  final String channel;
  final String recipient;
  final String? about;
  final String status;
  DateTime? seenAt;
  final String? error;
  final String? subject;
  final String? text;
  final DateTime createdAt;
}

/// The server's words for each channel (back/src/services/words.js CHANNEL_WORDS).
const _fakeChannelWords = {'email': 'Email', 'whatsapp': 'WhatsApp', 'in_app': 'Student app'};

mixin _FakePromote on _FakeApiBase {
  /// The filters the Promote tab asked with, in order.
  final List<Map<String, String>> promoteQueries = [];

  /// How many sends one part of the Messages list holds; the rest is asked for with olderThan.
  int messageSendsAtOnce = 100;

  /// How many times messages to families were read.
  int messagesListCalls = 0;

  /// Every Promote sent, in order.
  final List<({List<int> studentIds, Map<String, dynamic> fromLevels, String reason})> promotes = [];

  /// Messages sent to families, for every academy.
  final List<FakeFamilyMessage> familyMessages = [];

  http.Response? _routePromote(String method, String path, Map<String, String> query, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/promote') {
      promoteQueries.add(query);
      final level = query['level'] == null ? null : int.tryParse(query['level']!);
      final minAccuracy = query['minAccuracy'] == null ? null : num.tryParse(query['minAccuracy']!);
      final testIds = (query['assessmentIds'] ?? '').split(',').where((v) => v.isNotEmpty).map(int.parse).toSet();
      final rows = <Map<String, dynamic>>[];
      for (final row in students) {
        final s = row.student;
        if (row.academyId != a.id || s.status != StudentStatus.active) continue;
        if (level != null && s.level != level) continue;
        final counted = [
          for (final r in row.results)
            if (r.accuracyPercent != null && (testIds.isEmpty || testIds.contains(r.assessmentId))) r,
        ];
        final marks = [for (final r in counted) r.accuracyPercent!];
        final avg = marks.isEmpty ? null : marks.reduce((x, y) => x + y) / marks.length;
        // Marks out of the paper over the same tests; a test with no paper is left out (A-13).
        final papers = [for (final r in counted) if (r.score != null && r.outOf > 0) r];
        double? mean(num Function(StudentResult r) pick) =>
            papers.isEmpty ? null : papers.map(pick).reduce((x, y) => x + y) / papers.length;
        if (minAccuracy != null && (avg == null || avg < minAccuracy)) continue;
        rows.add({
          'id': s.id,
          'name': s.name,
          'rollNo': s.rollNo,
          'level': s.level,
          'levelName': s.levelName,
          'averageAccuracy': avg,
          'averageScore': mean((r) => r.score!),
          'averageOutOf': mean((r) => r.outOf),
          'tests': marks.length,
          'canPromote': s.level < 8,
        });
      }
      final academyTests = [
        for (final t in assessments)
          if (t.academyId == a.id && t.status != AssessmentStatus.draft) t,
      ]..sort((x, y) => (y.endsAt ?? DateTime(0)).compareTo(x.endsAt ?? DateTime(0)));
      return _jsonOk({
        'data': rows,
        'tests': [
          for (final t in academyTests)
            {
              'id': t.id,
              'name': t.name,
              'levels': t.countsByLevel.keys.toList(),
              if (t.endsAt != null) 'sentAt': t.endsAt!.toUtc().toIso8601String(),
            },
        ],
      });
    }

    if (method == 'POST' && path == '/promote') {
      final studentIds = ((body['studentIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final reason = body['reason'] as String;
      final rows = students.where((s) => s.academyId == a.id && studentIds.contains(s.student.id)).toList();
      if (rows.length != studentIds.toSet().length) {
        return _jsonError(404, ApiErrorCodes.notFound, 'No such student.');
      }
      promotes.add((
        studentIds: studentIds,
        fromLevels: body['fromLevels'] as Map<String, dynamic>,
        reason: reason,
      ));
      final promoted = <Map<String, dynamic>>[];
      for (final row in rows) {
        final s = row.student;
        final to = s.level + 1;
        row.student = Student(
          id: s.id,
          name: s.name,
          level: to,
          levelName: levelNameOf(to),
          status: s.status,
          statusWords: s.statusWords,
          rollNo: s.rollNo,
        );
        promoted.add({
          'id': s.id,
          'name': s.name,
          'fromLevel': s.level,
          'toLevel': to,
          'fromLevelName': s.levelName,
          'toLevelName': levelNameOf(to),
        });
      }
      return _jsonOk({'promoted': promoted});
    }

    if (method == 'POST' && path == '/announcements') {
      final level = body['level'] as int?;
      final about = level == null ? 'All families' : levelNameOf(level);
      final families = [
        for (final s in students)
          if (s.academyId == a.id && s.student.status == StudentStatus.active && (level == null || s.student.level == level))
            s.student,
      ];
      // Newest first, like the server's list.
      familyMessages.insertAll(0, [
        for (final s in families)
          FakeFamilyMessage(
            id: 9000 + familyMessages.length + s.id,
            sendId: 9000 + familyMessages.length,
            academyId: a.id,
            studentId: s.id,
            studentName: s.name,
            trigger: 'announcement',
            triggerWords: 'Announcement',
            about: about,
            subject: 'Announcement',
            text: body['text'] as String,
          ),
      ]);
      return _jsonOk({'sent': families.length, 'about': about}, 201);
    }

    if (method == 'GET' && path == '/promote/messages') {
      messagesListCalls++;
      // Same rules as the server: search matches the student's name, the test
      // name (about) or the trigger words; studentId keeps one student's rows.
      final search = (query['search'] ?? '').trim().toLowerCase();
      final studentId = int.tryParse(query['studentId'] ?? '');
      final (kind, from) = (query['kind'], query['from']);
      final olderThan = int.tryParse(query['olderThan'] ?? '');
      bool has(String? text) => text != null && text.toLowerCase().contains(search);
      final own = [
        for (final m in familyMessages)
          if (m.academyId == a.id) m,
      ];
      final found = [
        for (final m in own)
          if ((studentId == null || m.studentId == studentId) &&
              (kind == null || m.triggerWords == kind) &&
              (from == null || !toIst(m.createdAt).isBefore(DateTime.parse('${from}T00:00:00Z'))) &&
              (search.isEmpty || has(m.studentName) || has(m.about) || has(m.triggerWords)))
            m,
      ];
      // In the order of the list, as the tests add them: newest first.
      final sends = {for (final m in found) m.sendId}.toList();
      final start = olderThan == null ? 0 : sends.indexOf(olderThan) + 1;
      final part = sends.skip(start).take(messageSendsAtOnce).toSet();
      return _jsonOk({
        'older': start + part.length < sends.length ? part.last : null,
        'kinds': {for (final m in own) m.triggerWords}.toList()..sort(),
        'data': [
          for (final m in found)
            if (part.contains(m.sendId))
              {
                'id': m.id,
                'sendId': m.sendId,
                'studentId': m.studentId,
                'studentName': m.studentName,
                'trigger': m.trigger,
                'triggerWords': m.triggerWords,
                'channel': m.channel,
                'channelWords': _fakeChannelWords[m.channel] ?? m.channel,
                'recipient': m.recipient,
                'about': m.about,
                'status': m.status,
                'error': m.error,
                'subject': m.subject,
                'text': m.text,
                'seenAt': m.seenAt?.toUtc().toIso8601String(),
                'seenWords': m.channel == 'in_app' ? (m.seenAt == null ? 'Not seen' : 'Seen') : null,
                'createdAt': m.createdAt.toUtc().toIso8601String(),
                'sentAt': m.status == 'sent' ? m.createdAt.toUtc().toIso8601String() : null,
              },
        ],
      });
    }
    return null;
  }
}
