// AOS26: unit tests for shared duration, number, and IST date formatters.

import 'package:aos_academy_app/utils/dates.dart';
import 'package:aos_academy_app/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatDuration writes a time like every other page and handles null', () {
    expect(formatDuration(null), '-');
    expect(formatDuration(5), '0:05');
    expect(formatDuration(492), '8:12');
    expect(formatDuration(600), '10:00');
  });

  test('formatNumber drops trailing .0 and keeps one decimal place otherwise', () {
    expect(formatNumber(42), '42');
    expect(formatNumber(42.0), '42');
    expect(formatNumber(42.54), '42.5');
  });

  test('formatDay and IST wall-clock conversion match UTC+05:30', () {
    final utc = DateTime.utc(2027, 1, 11, 20, 0); // 12 Jan 2027 01:30 IST
    expect(formatDay(utc), '12 Jan 2027');
    final ist = toIst(utc);
    expect(fromIst(DateTime(ist.year, ist.month, ist.day), ist.hour, ist.minute), utc);
  });
}
