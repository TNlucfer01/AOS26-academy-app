// AOS26: the shared student picker: chip, search, ticks and Select all.

import 'package:aos_academy_app/ui/core/student_picker.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _S = ({int id, String name, int level, bool blocked});

void main() {
  const students = <_S>[
    (id: 1, name: 'Asha', level: 1, blocked: false),
    (id: 2, name: 'Bala', level: 2, blocked: false),
    (id: 3, name: 'Chitra', level: 2, blocked: true),
  ];
  var query = '';
  late StudentPicker<_S> picker;

  setUp(() {
    query = '';
    picker = StudentPicker<_S>(
      all: () => students,
      idOf: (s) => s.id,
      nameOf: (s) => s.name,
      levelOf: (s) => s.level,
      canPick: (s) => !s.blocked,
      query: () => query,
    );
  });

  List<int> shown() => [for (final s in picker.shown) s.id];

  test('the chip and the search narrow the list, and ticks are kept', () {
    picker.toggle(1);
    picker.chooseLevel(2);
    expect(shown(), [2, 3]);
    query = 'bal';
    expect(shown(), [2]);
    expect(picker.ids, {1});

    picker.chooseLevel(2);
    query = '';
    expect(shown(), [1, 2, 3]);
  });

  test("a student who can't be picked is left out", () {
    picker.toggle(3);
    expect(picker.ids, isEmpty);
    picker.toggleAllShown();
    expect(picker.ids, {1, 2});
    expect(picker.allShownPicked, isTrue);
  });

  test('Select all, then again, clears only what is shown', () {
    picker.toggle(1);
    picker.chooseLevel(2);
    picker.toggleAllShown();
    expect(picker.ids, {1, 2});
    picker.toggleAllShown();
    expect(picker.ids, {1});
  });
}
