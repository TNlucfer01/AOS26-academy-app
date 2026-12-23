// AOS26: pretend competitions and registrations for tests (#13 onward).

import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/level.dart';

class FakeCompetition {
  FakeCompetition({
    required this.id,
    required this.name,
    this.status = CompetitionStatus.registrationOpen,
    this.feePerStudentPaise = 15000,
    this.seats = 10,
    this.fromHour = 9,
    this.toHour = 21,
    this.resultsDueAt,
    DateTime? examOpensAt,
  }) : examOpensAt = examOpensAt ?? DateTime.utc(2027, 1, 20, 3, 30); // 09:00 IST

  final int id;
  final String name;
  CompetitionStatus status;
  final int feePerStudentPaise;
  int seats;
  final int fromHour;
  final int toHour;
  final DateTime examOpensAt;

  /// When results are due (results_release_at), until they are out.
  DateTime? resultsDueAt;

  String get statusWords => switch (status) {
        CompetitionStatus.registrationOpen => 'Registration',
        CompetitionStatus.examLive => 'Exam live',
        CompetitionStatus.marked => 'Marked',
        CompetitionStatus.resultsReleased => 'Results out',
      };

  List<CompetitionSlot> get slots => [
        for (var h = fromHour; h < toHour; h++) CompetitionSlot(hour: h, label: slotLabel(h)),
      ];
}

String slotLabel(int hour) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(hour)}:00–${two(hour + 1)}:00';
}

class FakeRegistration {
  FakeRegistration({
    required this.id,
    required this.competitionId,
    required this.academyId,
    required this.studentId,
    required this.studentName,
    this.level = 2,
    this.slot = 9,
    this.paid = false,
  });

  final int id;
  final int competitionId;
  final int academyId;
  final int studentId;
  final String studentName;
  final int level;
  int slot;
  bool paid;

  Registration toModel() => Registration(
        id: id,
        studentId: studentId,
        studentName: studentName,
        rollNo: 'R-$studentId',
        levelName: levelNameOf(level),
        slot: slot,
        slotLabel: slotLabel(slot),
        paid: paid,
        paidWords: paid ? 'Paid' : 'Not paid',
      );
}

List<FakeCompetition> defaultFakeCompetitions() => [
      FakeCompetition(id: 1, name: 'Spring Cup'),
      FakeCompetition(id: 2, name: 'Free Practice Cup', feePerStudentPaise: 0, seats: 3),
      FakeCompetition(
        id: 3,
        name: 'Autumn Cup',
        status: CompetitionStatus.resultsReleased,
        examOpensAt: DateTime.utc(2026, 10, 4, 3, 30),
      ),
      FakeCompetition(
        id: 4,
        name: 'Winter Cup',
        status: CompetitionStatus.marked,
        resultsDueAt: DateTime.utc(2027, 1, 30, 4, 30),
      ),
    ];

/// Sri Abacus (academy 1) has Anu paid and Anitha unpaid in the Spring Cup,
/// Anu in the Autumn Cup; another academy has a student in the Spring and
/// Winter Cups.
List<FakeRegistration> defaultFakeRegistrations() => [
      FakeRegistration(id: 1, competitionId: 1, academyId: 1, studentId: 11, studentName: 'Anu', level: 1, paid: true),
      FakeRegistration(id: 2, competitionId: 1, academyId: 1, studentId: 13, studentName: 'Anitha', slot: 10),
      FakeRegistration(id: 3, competitionId: 1, academyId: 2, studentId: 21, studentName: 'Arun', level: 1, paid: true),
      FakeRegistration(id: 4, competitionId: 3, academyId: 1, studentId: 11, studentName: 'Anu', level: 1, paid: true),
      FakeRegistration(id: 5, competitionId: 4, academyId: 2, studentId: 21, studentName: 'Arun', level: 1, paid: true),
    ];

class FakeCompetitionResult {
  const FakeCompetitionResult({
    required this.registrationId,
    this.score,
    this.outOf = 100,
    this.timeTakenSeconds,
    this.rankInLevel,
    this.absent = false,
  });

  final int registrationId;
  final int? score;
  final int outOf;
  final int? timeTakenSeconds;
  final int? rankInLevel;
  final bool absent;
}

List<FakeCompetitionResult> defaultFakeCompetitionResults() => [
      const FakeCompetitionResult(
        registrationId: 4,
        score: 94,
        outOf: 100,
        timeTakenSeconds: 410,
        rankInLevel: 1,
      ),
    ];
