// AOS26: the Promote tab (ticket #21): students with their marks, the
// filters, a promote and the log of messages sent to families. The system
// never promotes on its own (D-6).

import 'delivery.dart';
import 'level.dart';

/// Marks (the lowest average accuracy %), several tests and one level.
class PromoteFilter {
  const PromoteFilter({this.level, this.minAccuracy, this.assessmentIds = const {}});

  final int? level;
  final int? minAccuracy;
  final Set<int> assessmentIds;

  bool get isEmpty => level == null && minAccuracy == null && assessmentIds.isEmpty;

  Map<String, String> toQuery() => {
        if (level != null) 'level': '$level',
        if (minAccuracy != null) 'minAccuracy': '$minAccuracy',
        if (assessmentIds.isNotEmpty) 'assessmentIds': (assessmentIds.toList()..sort()).join(','),
      };

  PromoteFilter copyWith({int? Function()? level, int? Function()? minAccuracy, Set<int>? assessmentIds}) =>
      PromoteFilter(
        level: level == null ? this.level : level(),
        minAccuracy: minAccuracy == null ? this.minAccuracy : minAccuracy(),
        assessmentIds: assessmentIds ?? this.assessmentIds,
      );
}

class PromoteStudent {
  const PromoteStudent({
    required this.id,
    required this.name,
    required this.level,
    required this.levelName,
    required this.tests,
    required this.canPromote,
    this.rollNo,
    this.averageAccuracy,
    this.averageScore,
    this.averageOutOf,
  });

  final int id;
  final String name;
  final String? rollNo;
  final int level;
  final String levelName;

  /// Average accuracy % over the tests counted, or null with no tests.
  final double? averageAccuracy;

  /// Average marks out of the paper over the same tests (A-13 "46/50"), or
  /// null when the server can't find the papers (or is older).
  final double? averageScore;
  final double? averageOutOf;
  final int tests;

  /// False at Level 8, the top level.
  final bool canPromote;

  factory PromoteStudent.fromJson(Map<String, dynamic> json) {
    final level = (json['level'] as num).toInt();
    return PromoteStudent(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      rollNo: json['rollNo'] as String?,
      level: level,
      levelName: json['levelName'] as String? ?? levelNameOf(level),
      averageAccuracy: (json['averageAccuracy'] as num?)?.toDouble(),
      averageScore: (json['averageScore'] as num?)?.toDouble(),
      averageOutOf: (json['averageOutOf'] as num?)?.toDouble(),
      tests: (json['tests'] as num?)?.toInt() ?? 0,
      canPromote: json['canPromote'] as bool? ?? true,
    );
  }
}

/// A test the Tests filter offers.
class PromoteTest {
  const PromoteTest({required this.id, required this.name, this.sentAt});

  final int id;
  final String name;
  final DateTime? sentAt;

  factory PromoteTest.fromJson(Map<String, dynamic> json) => PromoteTest(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        sentAt: json['sentAt'] == null ? null : DateTime.parse(json['sentAt'] as String),
      );
}

class PromoteList {
  const PromoteList({required this.students, required this.tests});

  final List<PromoteStudent> students;
  final List<PromoteTest> tests;

  factory PromoteList.fromJson(Map<String, dynamic> json) => PromoteList(
        students: [
          for (final s in json['data'] as List<dynamic>) PromoteStudent.fromJson(s as Map<String, dynamic>),
        ],
        tests: [
          for (final t in (json['tests'] as List<dynamic>? ?? const [])) PromoteTest.fromJson(t as Map<String, dynamic>),
        ],
      );
}

/// One student after Promote: the old and the new level.
class Promoted {
  const Promoted({required this.id, required this.name, required this.fromLevelName, required this.toLevelName});

  final int id;
  final String name;
  final String fromLevelName;
  final String toLevelName;

  factory Promoted.fromJson(Map<String, dynamic> json) => Promoted(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        fromLevelName: json['fromLevelName'] as String,
        toLevelName: json['toLevelName'] as String,
      );
}

/// What a message was for; the screen picks the colour.
enum FamilyMessageKind { login, levelChange, plan, announcement, other }

/// A message sent to a student's family (the notification log).
class FamilyMessage {
  const FamilyMessage({
    required this.id,
    required this.studentName,
    required this.triggerWords,
    required this.channel,
    required this.channelWords,
    required this.recipient,
    required this.status,
    required this.createdAt,
    this.about,
    this.seenAt,
    this.seenWords,
    this.error,
    this.subject,
    this.text,
    this.trigger,
    int? sendId,
  }) : sendId = sendId ?? id;

  /// The same for every family one send went to.
  final int sendId;

  /// The server's code for what the message was (login_details, ...).
  final String? trigger;

  final int id;
  final String studentName;

  /// The message as the family got it, for the detail view; null from an
  /// older server, or for a login, whose text (with its password) isn't kept.
  final String? subject;
  final String? text;

  /// The server's words for what the message was ("Assessment sent").
  final String triggerWords;

  /// email | whatsapp | in_app (#98)
  final String channel;

  /// The server's words for the channel ("Email", "WhatsApp", "Student app").
  final String channelWords;
  final String recipient;

  /// What the message was about (the test name), or null.
  final String? about;

  /// When the family opened an in-app message in the Student app.
  final DateTime? seenAt;

  /// "Seen" or "Not seen" for an in-app message; null for Email and WhatsApp.
  final String? seenWords;

  /// sending | sent | failed
  final String status;

  /// Why it wasn't sent, in the server's words, or null.
  final String? error;
  final DateTime createdAt;

  bool get failed => status == 'failed';

  /// Gone out; one still sending isn't yet.
  bool get sent => status == 'sent';

  /// From the server's code, so it can reword [triggerWords] freely.
  FamilyMessageKind get kind => switch (trigger) {
        'login_details' => FamilyMessageKind.login,
        'promotion' => FamilyMessageKind.levelChange,
        'announcement' => FamilyMessageKind.announcement,
        'manual_whatsapp' || 'usage_80' || 'usage_100' || 'days_7' || 'days_3' || 'days_1' || 'expired' =>
          FamilyMessageKind.plan,
        _ => FamilyMessageKind.other,
      };

  /// "Asha K. · Weekly 14", or the name alone.
  String get title => about == null || about!.isEmpty ? studentName : '$studentName · $about';

  /// Channel · destination · result (#116), e.g. "Email · a@b.com · Sent" or
  /// "Student app · Seen 19 Dec". The same words as the student page and the login view.
  String get deliveryWords => deliveryLine(
        channel: channel,
        channelWords: channelWords,
        to: channel == 'in_app' ? null : recipient,
        status: status,
        error: error,
        seenAt: seenAt,
      );

  factory FamilyMessage.fromJson(Map<String, dynamic> json) => FamilyMessage(
        id: (json['id'] as num).toInt(),
        sendId: (json['sendId'] as num?)?.toInt(),
        studentName: json['studentName'] as String? ?? '',
        triggerWords: json['triggerWords'] as String? ?? json['trigger'] as String,
        channel: json['channel'] as String,
        channelWords: json['channelWords'] as String? ?? json['channel'] as String,
        recipient: json['recipient'] as String? ?? '',
        about: json['about'] as String?,
        status: json['status'] as String,
        seenAt: json['seenAt'] == null ? null : DateTime.parse(json['seenAt'] as String),
        seenWords: json['seenWords'] as String?,
        error: json['error'] as String?,
        trigger: json['trigger'] as String?,
        subject: json['subject'] as String?,
        text: json['text'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// One part of the Messages list: whole sends, the newest first.
class FamilyMessagesPart {
  const FamilyMessagesPart({required this.messages, this.older, this.kinds = const []});

  final List<FamilyMessage> messages;

  /// What to ask for the next part with, or null when this was the last one.
  final int? older;

  /// Every kind of message the academy's families ever got, for the filter.
  final List<String> kinds;

  factory FamilyMessagesPart.fromJson(Map<String, dynamic> json) => FamilyMessagesPart(
        messages: [for (final m in json['data'] as List<dynamic>) FamilyMessage.fromJson(m as Map<String, dynamic>)],
        older: (json['older'] as num?)?.toInt(),
        kinds: [for (final k in json['kinds'] as List<dynamic>? ?? const []) k as String],
      );
}

/// The messages of one send, shown as one row (#142).
extension FamilyMessageGroup on List<FamilyMessage> {
  int get sentCount => where((m) => m.sent).length;

  /// Every channel the send used, in the server's words: "Email, Student app".
  String get channelsLabel => {for (final m in this) m.channelWords}.join(', ');
}
