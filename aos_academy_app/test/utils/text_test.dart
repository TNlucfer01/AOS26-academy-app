// AOS26: unit tests for shared text helpers.

import 'package:aos_academy_app/utils/text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('plural formats singular, default plural, and custom plural forms', () {
    expect(plural(0, 'student'), '0 students');
    expect(plural(1, 'student'), '1 student');
    expect(plural(3, 'student'), '3 students');
    expect(plural(1, 'unpaid entry', 'unpaid entries'), '1 unpaid entry');
    expect(plural(2, 'unpaid entry', 'unpaid entries'), '2 unpaid entries');
  });

  test('initialsOf takes the first letters of the first two words', () {
    expect(initialsOf('Anu'), 'A');
    expect(initialsOf('  anu   kumar devi '), 'AK');
    expect(initialsOf('   '), '');
  });
}
