// AOS26: pretend students for tests (#8 onward), each tied to a fake academy.

import 'package:aos_academy_app/domain/models/level.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';

class FakeStudent {
  FakeStudent(
    this.academyId,
    this.student, {
    this.results = const [],
    this.certificates = const [],
    this.deleteBlockedReason,
  });

  final int academyId;
  Student student;
  List<StudentResult> results;
  List<StudentCertificate> certificates;

  /// The server's reason when this student can't be deleted (D-72), or null.
  String? deleteBlockedReason;

  /// Level changes with their reasons (#12), newest first.
  List<LevelChange> levelHistory = [];

  // Edited details (#11)
  String fatherName = 'Kumar';
  String motherName = 'Lata';
  String parentPhone = '9876543210';
  String whatsapp = '9876543210';
  String email = 'parent@test.local';
}

const studentStatusChoices = [
  StatusChoice(value: 'waiting_approval', words: 'Waiting approval'),
  StatusChoice(value: 'active', words: 'Active'),
];

final levelChoices = [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))];

Student fakeStudent(int id, String name, int level, {bool waiting = false}) => Student(
      id: id,
      name: name,
      level: level,
      levelName: levelNameOf(level),
      status: waiting ? StudentStatus.waitingApproval : StudentStatus.active,
      statusWords: waiting ? 'Waiting approval' : 'Active',
      rollNo: 'R-$id',
    );

List<FakeStudent> defaultFakeStudents() => [
      FakeStudent(
        1,
        fakeStudent(11, 'Anu', 1),
        results: [
          StudentResult(
            attemptId: 31,
            assessmentId: 3,
            name: 'Weekly test 1',
            takenAt: DateTime.utc(2026, 11, 10, 5),
            levelName: 'Pre-level',
            score: 40,
            outOf: 50,
            accuracyPercent: 80,
            timeTakenSeconds: 540,
          ),
          StudentResult(
            attemptId: 32,
            assessmentId: 4,
            name: 'Weekly test 2',
            takenAt: DateTime.utc(2026, 12, 10, 5),
            levelName: 'Level 1',
            score: 45,
            outOf: 50,
            accuracyPercent: 90,
            timeTakenSeconds: 600,
            autoSubmitted: true,
          ),
        ],
        deleteBlockedReason: 'Cannot delete this student because they have assessment attempts.',
        certificates: [
          StudentCertificate(
            id: 1,
            title: 'State Abacus 2026',
            levelName: 'Pre-level',
            rankInLevel: 2,
            createdAt: DateTime.utc(2026, 12, 12),
          ),
        ],
      ),
      FakeStudent(1, fakeStudent(12, 'Kavin', 2, waiting: true)),
      FakeStudent(1, fakeStudent(13, 'Anitha', 2)),
      FakeStudent(2, fakeStudent(21, 'Arun', 1)),
    ];
