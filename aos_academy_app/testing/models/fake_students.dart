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
    this.archiveBlockedReason,
  });

  final int academyId;
  Student student;
  List<StudentResult> results;
  List<StudentCertificate> certificates;

  /// The server's reason when this student can't be deleted (D-72), or null.
  String? deleteBlockedReason;

  /// The server's reason when something is in progress and this student
  /// can't be archived yet (#92), or null.
  String? archiveBlockedReason;

  /// When they were archived (#92); null unless Archived.
  DateTime? archivedAt;

  /// The server's canArchive refusal (student.lifecycle.js), or null.
  String? get archiveRefusal => switch (student.status) {
        StudentStatus.archived => '${student.name} is already archived.',
        StudentStatus.waitingApproval =>
          '${student.name} is waiting for approval. Approve them first, or delete them.',
        StudentStatus.active => archiveBlockedReason,
      };

  /// Archive (or, with [at] null, unarchive back to Active), as the server does.
  void archive(DateTime? at) {
    archivedAt = at;
    final s = student;
    student = Student(
      id: s.id,
      name: s.name,
      level: s.level,
      levelName: s.levelName,
      status: at == null ? StudentStatus.active : StudentStatus.archived,
      statusWords: at == null ? 'Active' : 'Archived',
      rollNo: s.rollNo,
    );
  }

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
  StatusChoice(value: 'archived', words: 'Archived'),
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
