// AOS26: a busy Home for tests (#7).

import 'package:aos_academy_app/domain/models/home_activity.dart';

const busyHomeActivity = HomeActivity(
  waitingApproval: [WaitingStudent(id: 31, name: 'Kavin', level: 2)],
  unpaidEntries: [
    UnpaidEntries(competitionId: 4, competitionName: 'State Abacus 2027', entries: 3, amountPaise: 75000),
  ],
  lastTest: LastTest(
    id: 9,
    name: 'Weekly test 6',
    levels: [
      LevelResult(level: 1, took: 5, averageAccuracy: 82.4),
      LevelResult(level: 2, took: 3, averageAccuracy: 71),
    ],
  ),
  topStudents: [TopStudent(level: 1, studentId: 12, name: 'Anu', averageAccuracy: 96.5, tests: 4)],
  recentAssessments: [
    RecentAssessment(
      id: 10,
      name: 'Weekly test 7',
      statusWords: 'Running',
      running: true,
      assigned: 8,
      took: 2,
      averageScore: 18.5,
    ),
    RecentAssessment(id: 9, name: 'Weekly test 6', statusWords: 'Closed', running: false, assigned: 8, took: 8),
  ],
);
