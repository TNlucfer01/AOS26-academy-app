// AOS26: StudentList reads the whole-academy counts for A-07's title and
// chips, and still reads an older server's answer without them.

import 'package:aos_academy_app/domain/models/student.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads allCount and each status choice count', () {
    final list = StudentList.fromJson({
      'students': <Object>[],
      'total': 0,
      'allCount': 82,
      'statusChoices': [
        {'value': 'waiting_approval', 'words': 'Waiting approval', 'count': 3},
        {'value': 'active', 'words': 'Active', 'count': 79},
      ],
    });
    expect(list.total, 0, reason: 'total is the filtered rows');
    expect(list.allCount, 82);
    expect(list.statusChoices.map((c) => c.count), [3, 79]);
  });

  test('an older server with no counts leaves them null', () {
    final list = StudentList.fromJson({
      'students': <Object>[],
      'total': 2,
      'statusChoices': [
        {'value': 'active', 'words': 'Active'},
      ],
    });
    expect(list.allCount, isNull);
    expect(list.statusChoices.single.count, isNull);
  });
}
