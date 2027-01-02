// AOS26: the student group model (AD-39). Its screens are gone; the model stays.

import 'package:aos_academy_app/domain/models/student_group.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the average says how it moved', () {
    String words(num? now, num? before) => GroupResults.fromJson(
          {'averagePercent': now, 'beforePercent': before, 'taken': 1, 'missed': 0},
        ).words;
    expect(words(84, 78), '84% average, up from 78%');
    expect(words(70, 78), '70% average, down from 78%');
    expect(words(78, 78), '78% average, the same as before');
    expect(words(84, null), '84% average');
    expect(words(79.7, 79.5), '79.7% average, up from 79.5%', reason: 'one decimal, as on every other page');
    expect(words(null, 78), 'No marks in the last 30 days');
  });
}
