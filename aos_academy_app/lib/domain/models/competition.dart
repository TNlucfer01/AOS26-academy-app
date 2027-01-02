// AOS26: competitions as the Academy app sees them (ticket #13 onward):
// date, fee, seats left, status, and this academy's own entries.

import 'student.dart';

/// Lifecycle state of a competition as reported by the backend.
enum CompetitionStatus {
  registrationOpen('registration_open'),
  examLive('exam_live'),
  marked('marked'),
  resultsReleased('results_released'),

  /// One that a newer server knows and this app doesn't: its words are shown,
  /// and nothing is offered for it.
  unknown('');

  const CompetitionStatus(this.wire);
  final String wire;

  static CompetitionStatus fromWire(String value) => switch (value) {
        'registration_open' => CompetitionStatus.registrationOpen,
        'exam_live' => CompetitionStatus.examLive,
        'marked' => CompetitionStatus.marked,
        'results_released' => CompetitionStatus.resultsReleased,
        _ => CompetitionStatus.unknown,
      };
}

class CompetitionSlot {
  const CompetitionSlot({required this.hour, required this.label});

  /// The IST hour the slot starts (9 is 09:00 to 10:00).
  final int hour;

  /// "09:00–10:00", from the server.
  final String label;

  factory CompetitionSlot.fromJson(Map<String, dynamic> json) =>
      CompetitionSlot(hour: (json['hour'] as num).toInt(), label: json['label'] as String);
}

class Competition {
  const Competition({
    required this.id,
    required this.name,
    required this.examOpensAt,
    required this.feePerStudentPaise,
    required this.seats,
    required this.seatsLeft,
    required this.status,
    required this.statusWords,
    required this.canRegister,
    this.slots = const [],
    this.timeLimitMinutes = 15,
    this.description,
    this.myCount = 0,
    this.myPaidCount = 0,
    this.registrationClosesAt,
    this.resultsDueAt,
    this.mySatCount,
    this.myBest,
  });

  final int id;
  final String name;
  final String? description;

  /// When the first slot opens; its day is the exam day.
  final DateTime examOpensAt;
  final List<CompetitionSlot> slots;
  final int timeLimitMinutes;
  final int feePerStudentPaise;
  final int seats;

  /// Seats left across every academy.
  final int seatsLeft;

  final CompetitionStatus status;

  /// The server's words for the status (D-74): "Registration open", "Results out".
  final String statusWords;

  /// True while registration is open (#14).
  final bool canRegister;

  /// Register is offered only while there is a seat to register for.
  bool get offersRegister => canRegister && seatsLeft > 0;

  bool get resultsOut => status == CompetitionStatus.resultsReleased;

  /// This academy's entries, and how many of them are paid.
  final int myCount;
  final int myPaidCount;
  int get myUnpaidCount => myCount - myPaidCount;

  /// When registration closes (the first slot), while it is open.
  final DateTime? registrationClosesAt;

  /// When results are due, until they are out.
  final DateTime? resultsDueAt;

  /// How many of this academy's students sat; null from an older server.
  final int? mySatCount;

  /// This academy's best ranked student, once results are out.
  final CompetitionBest? myBest;

  bool get free => feePerStudentPaise == 0;

  /// Fee for [count] students, in paise.
  int feeTotal(int count) => count * feePerStudentPaise;

  factory Competition.fromJson(Map<String, dynamic> json) => Competition(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        description: json['description'] as String?,
        examOpensAt: DateTime.parse(json['examOpensAt'] as String),
        slots: [
          for (final s in (json['slots'] as List<dynamic>? ?? const []))
            CompetitionSlot.fromJson(s as Map<String, dynamic>),
        ],
        timeLimitMinutes: (json['timeLimitMinutes'] as num?)?.toInt() ?? 15,
        feePerStudentPaise: (json['feePerStudentPaise'] as num).toInt(),
        seats: (json['seats'] as num).toInt(),
        seatsLeft: (json['seatsLeft'] as num).toInt(),
        status: CompetitionStatus.fromWire(json['status'] as String),
        statusWords: json['statusWords'] as String,
        canRegister: json['canRegister'] as bool? ?? false,
        myCount: (json['myCount'] as num?)?.toInt() ?? 0,
        myPaidCount: (json['myPaidCount'] as num?)?.toInt() ?? 0,
        registrationClosesAt: _date(json['registrationClosesAt']),
        resultsDueAt: _date(json['resultsDueAt']),
        mySatCount: (json['mySatCount'] as num?)?.toInt(),
        myBest: json['myBest'] == null ? null : CompetitionBest.fromJson(json['myBest'] as Map<String, dynamic>),
      );
}

DateTime? _date(Object? value) => value == null ? null : DateTime.parse(value as String);

/// "Best: Harini, rank 3": this academy's best ranked student in a competition.
class CompetitionBest {
  const CompetitionBest({required this.studentName, required this.rank, required this.levelName});

  final String studentName;
  final int rank;
  final String levelName;

  factory CompetitionBest.fromJson(Map<String, dynamic> json) => CompetitionBest(
        studentName: json['studentName'] as String,
        rank: (json['rank'] as num).toInt(),
        levelName: json['levelName'] as String? ?? '',
      );
}

/// One of this academy's students entered in a competition.
class Registration {
  const Registration({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.levelName,
    required this.slot,
    required this.slotLabel,
    required this.paid,
    required this.paidWords,
    this.rollNo,
  });

  final int id;
  final int studentId;
  final String studentName;
  final String? rollNo;
  final String levelName;
  final int slot;
  final String slotLabel;
  final bool paid;

  /// "Paid" or "Not paid", from the server.
  final String paidWords;

  /// Paid entries can never be withdrawn.
  bool get withdrawable => !paid;

  /// Whether Remove is offered for this entry in [competition]. It stays after
  /// registration has closed, so the server can say why not (AD-18).
  bool canWithdraw(Competition competition) => withdrawable && !competition.resultsOut;

  /// Whether Change exam time is offered, in the same way: until the results are out.
  bool canMove(Competition competition) => !competition.resultsOut && competition.slots.length > 1;

  factory Registration.fromJson(Map<String, dynamic> json) => Registration(
        id: (json['id'] as num).toInt(),
        studentId: (json['studentId'] as num).toInt(),
        studentName: json['studentName'] as String,
        rollNo: json['rollNo'] as String?,
        levelName: json['levelName'] as String,
        slot: (json['slot'] as num).toInt(),
        slotLabel: json['slotLabel'] as String,
        paid: json['paid'] as bool,
        paidWords: json['paidWords'] as String,
      );
}

/// A competition with this academy's entries in it (A-10).
class CompetitionEntries {
  const CompetitionEntries({required this.competition, this.registrations = const [], this.unpaidNote});

  final Competition competition;
  final List<Registration> registrations;

  /// "Unpaid students are removed when the first exam starts.", while any are unpaid.
  final String? unpaidNote;

  /// This academy's unpaid entries, the ones Pay can choose from.
  List<Registration> get unpaid => [
        for (final r in registrations)
          if (!r.paid) r,
      ];

  /// Whether the academy can start a payment for unpaid entries.
  bool get canPay => competition.canRegister && unpaid.isNotEmpty;

  factory CompetitionEntries.fromJson(Map<String, dynamic> json) => CompetitionEntries(
        competition: Competition.fromJson(json['competition'] as Map<String, dynamic>),
        registrations: [
          for (final r in json['registrations'] as List<dynamic>) Registration.fromJson(r as Map<String, dynamic>),
        ],
        unpaidNote: json['unpaidNote'] as String?,
      );
}

/// One of this academy's active students on the Register screen (#14).
class StudentToRegister {
  const StudentToRegister({
    required this.id,
    required this.name,
    required this.level,
    required this.levelName,
    required this.registered,
    this.rollNo,
  });

  final int id;
  final String name;
  final String? rollNo;
  final int level;
  final String levelName;

  /// Already in this competition: shown greyed out.
  final bool registered;

  factory StudentToRegister.fromJson(Map<String, dynamic> json) => StudentToRegister(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        rollNo: json['rollNo'] as String?,
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String,
        registered: json['registered'] as bool,
      );
}

/// What the Register screen starts from (#14).
class RegisterChoices {
  const RegisterChoices({required this.competition, required this.students, this.levelChoices = const []});

  final Competition competition;
  final List<StudentToRegister> students;

  /// Pre-level and Level 1 to 8, worded by the server.
  final List<LevelChoice> levelChoices;

  factory RegisterChoices.fromJson(Map<String, dynamic> json) => RegisterChoices(
        competition: Competition.fromJson(json['competition'] as Map<String, dynamic>),
        students: [
          for (final s in json['students'] as List<dynamic>) StudentToRegister.fromJson(s as Map<String, dynamic>),
        ],
        levelChoices: LevelChoice.listFromJson(json['levelChoices']),
      );
}

/// One student and the slot (IST start hour) they sit in.
typedef EntryRequest = ({int studentId, int slot});

/// What a registration saved (#14).
class RegisterResult {
  const RegisterResult({
    required this.registrationIds,
    required this.free,
    required this.totalPaise,
    this.unpaidNote,
  });

  final List<int> registrationIds;

  /// Fee 0: paid at once, no payment step.
  final bool free;

  /// Fee x count, what Pay would cost for these entries.
  final int totalPaise;
  final String? unpaidNote;

  int get count => registrationIds.length;

  factory RegisterResult.fromJson(Map<String, dynamic> json) => RegisterResult(
        registrationIds: [
          for (final r in json['registrations'] as List<dynamic>) ((r as Map<String, dynamic>)['id'] as num).toInt(),
        ],
        free: json['free'] as bool? ?? false,
        totalPaise: (json['totalPaise'] as num?)?.toInt() ?? 0,
        unpaidNote: json['unpaidNote'] as String?,
      );
}

/// Summary counts for this academy's entries in a competition whose results are out.
class CompetitionResultSummary {
  const CompetitionResultSummary({
    this.totalEntries = 0,
    this.satCount = 0,
    this.absentCount = 0,
    this.topRank,
  });

  final int totalEntries;
  final int satCount;
  final int absentCount;
  final int? topRank;

  factory CompetitionResultSummary.fromJson(Map<String, dynamic> json) => CompetitionResultSummary(
        totalEntries: (json['totalEntries'] as num?)?.toInt() ?? 0,
        satCount: (json['satCount'] as num?)?.toInt() ?? 0,
        absentCount: (json['absentCount'] as num?)?.toInt() ?? 0,
        topRank: (json['topRank'] as num?)?.toInt(),
      );
}

/// One student's released Competition Result.
class CompetitionResultRow {
  const CompetitionResultRow({
    required this.registrationId,
    required this.studentId,
    required this.studentName,
    required this.level,
    required this.levelName,
    required this.slot,
    required this.slotLabel,
    required this.outOf,
    required this.absent,
    this.rollNo,
    this.score,
    this.timeTakenSeconds,
    this.rankInLevel,
  });

  final int registrationId;
  final int studentId;
  final String studentName;
  final String? rollNo;
  final int level;
  final String levelName;
  final int slot;
  final String slotLabel;
  final int? score;
  final int outOf;
  final int? timeTakenSeconds;
  final int? rankInLevel;
  final bool absent;

  factory CompetitionResultRow.fromJson(Map<String, dynamic> json) => CompetitionResultRow(
        registrationId: (json['registrationId'] as num).toInt(),
        studentId: (json['studentId'] as num).toInt(),
        studentName: json['studentName'] as String,
        rollNo: json['rollNo'] as String?,
        level: (json['level'] as num).toInt(),
        levelName: json['levelName'] as String,
        slot: (json['slot'] as num).toInt(),
        slotLabel: json['slotLabel'] as String,
        score: (json['score'] as num?)?.toInt(),
        outOf: (json['outOf'] as num).toInt(),
        timeTakenSeconds: (json['timeTakenSeconds'] as num?)?.toInt(),
        rankInLevel: (json['rankInLevel'] as num?)?.toInt(),
        absent: json['absent'] as bool? ?? false,
      );
}

/// Released competition results for this academy.
class CompetitionResults {
  const CompetitionResults({
    required this.competition,
    required this.summary,
    this.results = const [],
  });

  final Competition competition;
  final CompetitionResultSummary summary;
  final List<CompetitionResultRow> results;

  factory CompetitionResults.fromJson(Map<String, dynamic> json) => CompetitionResults(
        competition: Competition.fromJson(json['competition'] as Map<String, dynamic>),
        summary: CompetitionResultSummary.fromJson(
          (json['summary'] as Map<String, dynamic>?) ?? const {},
        ),
        results: [
          for (final r in (json['results'] as List<dynamic>? ?? const []))
            CompetitionResultRow.fromJson(r as Map<String, dynamic>),
        ],
      );
}
