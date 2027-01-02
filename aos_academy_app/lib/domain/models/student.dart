// AOS26: a student of the logged-in academy, as the Students list shows it
// (A-06, ticket #8).

import 'delivery.dart';
import 'level.dart';

/// Approval state of a student as reported by the backend.
enum StudentStatus {
  waitingApproval('waiting_approval'),
  active('active'),

  /// AD-21 (#92): can't log in, holds no place in the student limit.
  archived('archived'),

  /// One that a newer server knows and this app doesn't: its words are shown,
  /// and nothing is offered for it.
  unknown('');

  const StudentStatus(this.wire);
  final String wire;

  static StudentStatus fromWire(String value) => switch (value) {
        'waiting_approval' => StudentStatus.waitingApproval,
        'active' => StudentStatus.active,
        'archived' => StudentStatus.archived,
        _ => StudentStatus.unknown,
      };
}

class Student {
  const Student({
    required this.id,
    required this.name,
    required this.level,
    required this.status,
    required this.statusWords,
    this.rollNo,
    this._levelName,
  });

  final int id;
  final String name;

  /// 0 is Pre-level, then 1 to 8.
  final int level;
  final String? _levelName;

  /// The server's name for the level ("Pre-level", "Level 2").
  String get levelName => _levelName ?? levelNameOf(level);

  /// waiting_approval | active | archived
  final StudentStatus status;

  /// The server's words for the status (D-74).
  final String statusWords;
  final String? rollNo;

  bool get waitingApproval => status == StudentStatus.waitingApproval;

  bool get archived => status == StudentStatus.archived;

  factory Student.fromJson(Map<String, dynamic> json) => Student(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String?,
        status: StudentStatus.fromWire(json['status'] as String),
        statusWords: json['statusWords'] as String? ?? json['status'] as String,
        rollNo: json['rollNo'] as String?,
      );
}

/// One choice of the status filter: the code to filter by and the server's words for it.
class StatusChoice {
  const StatusChoice({required this.value, required this.words, this.count});

  final String value;
  final String words;

  /// How many of the academy's students have this status, whatever the
  /// filters; null from an older server.
  final int? count;
}

/// One choice of the level filter: the level, the server's name for it and, on the Students
/// list, how many students it has (#138).
class LevelChoice {
  const LevelChoice({required this.value, required this.words, this.count});

  final int value;
  final String words;

  /// The academy's students at this level, whatever the filters; null where
  /// the server sends none (an older server, or a screen with no counts).
  final int? count;

  /// "Level 3 42" with a count, else the words alone.
  String get label => count == null ? words : '$words $count';

  factory LevelChoice.fromJson(Map<String, dynamic> json) => LevelChoice(
        value: (json['value'] as num).toInt(),
        words: json['words'] as String,
        count: (json['count'] as num?)?.toInt(),
      );

  static List<LevelChoice> listFromJson(Object? raw) => [
        for (final c in ((raw as List?) ?? const []).cast<Map<String, dynamic>>()) LevelChoice.fromJson(c),
      ];
}

class StudentList {
  const StudentList({
    required this.students,
    required this.total,
    required this.statusChoices,
    this.allCount,
    this.levelChoices = const [],
  });

  final List<Student> students;
  /// The rows that match the search and filters.
  final int total;

  /// Every student in the academy, whatever the filters (A-07's title);
  /// null from an older server.
  final int? allCount;
  final List<StatusChoice> statusChoices;
  final List<LevelChoice> levelChoices;

  factory StudentList.fromJson(Map<String, dynamic> json) => StudentList(
        students: [
          for (final s in (json['students'] as List).cast<Map<String, dynamic>>()) Student.fromJson(s),
        ],
        total: (json['total'] as num?)?.toInt() ?? 0,
        allCount: (json['allCount'] as num?)?.toInt(),
        statusChoices: [
          for (final c in ((json['statusChoices'] as List?) ?? const []).cast<Map<String, dynamic>>())
            StatusChoice(
              value: c['value'] as String,
              words: c['words'] as String,
              count: (c['count'] as num?)?.toInt(),
            ),
        ],
        levelChoices: LevelChoice.listFromJson(json['levelChoices']),
      );
}

/// What the Students list is narrowed to.
class StudentFilter {
  const StudentFilter({this.search = '', this.level, this.status});

  final String search;
  final int? level;
  final String? status;

  /// A phone number typed as the app shows it, "91000 00060", is saved without
  /// the space, so it is searched without it.
  String get _sent {
    final words = search.trim();
    return RegExp(r'^[\d ]+$').hasMatch(words) ? words.replaceAll(' ', '') : words;
  }

  Map<String, String> toQuery() => {
        if (_sent.isNotEmpty) 'search': _sent,
        if (level != null) 'level': '$level',
        'status': ?status,
      };
}

/// What Add student sends (#9). Every field is required (the owner's rule).
class NewStudent {
  const NewStudent({
    required this.name,
    required this.fatherName,
    required this.motherName,
    required this.parentPhone,
    required this.whatsapp,
    required this.email,
    required this.level,
  });

  final String name;
  final String fatherName;
  final String motherName;
  final String parentPhone;
  final String whatsapp;
  final String email;
  final int level;

  Map<String, Object> toJson() => {
        'name': name.trim(),
        'fatherName': fatherName.trim(),
        'motherName': motherName.trim(),
        'parentPhone': parentPhone.trim(),
        'whatsapp': whatsapp.trim(),
        'email': email.trim(),
        'level': level,
      };
}

/// A new login, shown once on screen (#9). The server keeps only a hash.
class StudentLogin {
  const StudentLogin({required this.username, required this.password, this.sentTo = const []});

  final String username;
  final String password;

  /// Where it was sent and how it went, e.g. "Email · a@b.com · Sent".
  final List<Delivery> sentTo;

  factory StudentLogin.fromJson(Map<String, dynamic> json) => StudentLogin(
        username: json['username'] as String,
        password: json['password'] as String,
        sentTo: sentFromJson(json['sent']),
      );

  /// The server's list of where a login went, as the lines to show.
  static List<Delivery> sentFromJson(Object? raw) => [
        for (final s in ((raw as List?) ?? const []).cast<Map<String, dynamic>>()) _formatDelivery(s),
      ];

  /// The same words as Messages sent (#116): "Email · a@b.com · Sent".
  static Delivery _formatDelivery(Map<String, dynamic> s) {
    final rawTo = s['to'] ?? s['recipient'] ?? s['email'] ?? s['destination'];
    return delivery(
      channel: s['channel'] as String? ?? 'email',
      to: rawTo is String ? rawTo : null,
      status: s['status'] as String?,
      error: s['error'] as String?,
    );
  }
}

/// The answer to Add student and Approve: the student, and the login when
/// one was made.
class SavedStudent {
  const SavedStudent({required this.student, this.login});

  final Student student;
  final StudentLogin? login;

  factory SavedStudent.fromJson(Map<String, dynamic> json) => SavedStudent(
        student: Student.fromJson(json['student'] as Map<String, dynamic>),
        login: json['login'] == null ? null : StudentLogin.fromJson(json['login'] as Map<String, dynamic>),
      );
}
