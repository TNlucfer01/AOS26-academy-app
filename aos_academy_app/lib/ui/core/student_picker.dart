// AOS26: picking students from a list, for New assessment, Register, Promote
// and Add students: a level chip, the search, ticks, Select all, and who
// can't be picked. It holds no widgets and notifies nobody; its owner does.

import '../../utils/text.dart';

class StudentPicker<T> {
  StudentPicker({
    required this.all,
    required this.idOf,
    required this.nameOf,
    this.rollNoOf,
    this.levelOf,
    this.groupOf,
    this.canPick,
    this.query,
  });

  /// Every student the list could show, read again each time.
  final List<T> Function() all;
  final int Function(T student) idOf;
  final String Function(T student) nameOf;
  final String? Function(T student)? rollNoOf;

  /// Needed for the level chip to narrow the list.
  final int Function(T student)? levelOf;

  /// Needed for the group list to narrow it (AD-39).
  final int? Function(T student)? groupOf;

  /// Null means anyone can be picked.
  final bool Function(T student)? canPick;

  /// The search box's words.
  final String Function()? query;

  final Set<int> _ids = {};

  /// The picked ids, in the order they were picked.
  Set<int> get ids => Set.unmodifiable(_ids);

  /// The picked students in list order, including any the chip or search hides.
  List<T> get picked => [
        for (final s in all())
          if (_ids.contains(idOf(s))) s,
      ];

  int? _level;
  int? get level => _level;

  /// Tapping the chosen level again clears it.
  void chooseLevel(int? level) => _level = _level == level ? null : level;

  int? _group;
  int? get group => _group;

  /// Choosing the chosen group again clears it.
  void chooseGroup(int? group) => _group = _group == group ? null : group;

  /// The students under the level, the group and the search.
  List<T> get shown => [
        for (final s in all())
          if ((_level == null || levelOf?.call(s) == _level) &&
              (_group == null || groupOf?.call(s) == _group) &&
              matchesStudentQuery(nameOf(s), rollNoOf?.call(s), query?.call() ?? ''))
            s,
      ];

  List<T> get shownPickable => [
        for (final s in shown)
          if (_allowed(s)) s,
      ];

  bool get allShownPicked {
    final pickable = shownPickable;
    return pickable.isNotEmpty && pickable.every((s) => _ids.contains(idOf(s)));
  }

  bool isPicked(int id) => _ids.contains(id);

  /// Picks or drops one student. One who can't be picked is only dropped.
  void toggle(int id) {
    if (_ids.remove(id)) return;
    for (final s in all()) {
      if (idOf(s) == id && !_allowed(s)) return;
    }
    _ids.add(id);
  }

  /// Picks every shown student, or drops them when all are picked.
  void toggleAllShown() {
    final drop = allShownPicked;
    for (final s in shownPickable) {
      drop ? _ids.remove(idOf(s)) : _ids.add(idOf(s));
    }
  }

  void replace(Iterable<int> ids) => _ids
    ..clear()
    ..addAll(ids);

  void clear() => _ids.clear();

  bool _allowed(T student) => canPick?.call(student) ?? true;
}
