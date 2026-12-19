// AOS26: pretend students for tests (#8 onward), each tied to a fake academy.

import 'package:aos_academy_app/domain/models/level.dart';
import 'package:aos_academy_app/domain/models/student.dart';

class FakeStudent {
  FakeStudent(this.academyId, this.student);

  final int academyId;
  Student student;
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
      status: waiting ? 'waiting_approval' : 'active',
      statusWords: waiting ? 'Waiting approval' : 'Active',
      rollNo: 'R-$id',
    );

List<FakeStudent> defaultFakeStudents() => [
      FakeStudent(1, fakeStudent(11, 'Anu', 1)),
      FakeStudent(1, fakeStudent(12, 'Kavin', 2, waiting: true)),
      FakeStudent(1, fakeStudent(13, 'Anitha', 2)),
      FakeStudent(2, fakeStudent(21, 'Arun', 1)),
    ];
