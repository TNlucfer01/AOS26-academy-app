// AOS26: New group and Edit group (AD-39): its name, and which students are in
// it. A student is in one group, so ticking one of another group moves them.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/groups/groups_repository.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/student_picker.dart';

class GroupFormViewModel extends ChangeNotifier {
  GroupFormViewModel({required GroupsRepository groupsRepository, this.groupId}) {
    load = ScreenLoader<GroupList>(groupsRepository.getGroups, onValue: _fill);
    save = Command0<void>(
      () => groupsRepository.save(
        groupId,
        name: name.trim(),
        added: picked.difference(_atFirst).toList()..sort(),
        removed: _atFirst.difference(picked).toList()..sort(),
      ),
    );
  }

  static const maxNameLength = 40;

  /// Null for a new group.
  final int? groupId;

  late final ScreenLoader<GroupList> load;
  late final Command0<void> save;

  String get name => _name;
  String _name = '';
  set name(String value) => _edit(() => _name = value);

  bool _changed = false;
  bool get hasUnsavedChanges => _changed;

  bool _filled = false;

  /// Who was in the group when this opened. Only what changed since is sent,
  /// so a move made on another phone meanwhile stays.
  Set<int> _atFirst = const {};

  /// The group as it is now, once: a second load keeps what was changed here.
  void _fill(GroupList list) {
    if (_filled) return;
    _filled = true;
    if (groupId == null) return;
    _name = list.group(groupId)?.name ?? '';
    _picker.replace([
      for (final s in list.students)
        if (s.groupId == groupId) s.id,
    ]);
    _atFirst = {...picked};
  }

  /// What the server said about the group before an edit no longer holds.
  void _edit(void Function() change) {
    change();
    _changed = true;
    if (save.failed) save.clearResult();
    notifyListeners();
  }

  late final _picker = StudentPicker<GroupCandidate>(
    all: () => load.value?.students ?? const [],
    idOf: (s) => s.id,
    nameOf: (s) => s.name,
    rollNoOf: (s) => s.rollNo,
    levelOf: (s) => s.level,
    query: () => searchQuery,
  );

  String searchQuery = '';

  void search(String text) {
    if (text == searchQuery) return;
    searchQuery = text;
    notifyListeners();
  }

  Set<int> get picked => _picker.ids;
  List<GroupCandidate> get students => _picker.shown;
  bool isPicked(int id) => _picker.isPicked(id);
  void toggle(int id) => _edit(() => _picker.toggle(id));

  int? get levelFilter => _picker.level;
  void chooseLevel(int? level) {
    _picker.chooseLevel(level);
    notifyListeners();
  }

  /// Only the levels the academy has students in.
  List<LevelChoice> get levelChoices {
    final levels = {for (final s in load.value?.students ?? const <GroupCandidate>[]) s.level}.toList()..sort();
    return [for (final level in levels) LevelChoice(value: level, words: levelNameOf(level))];
  }

  /// The name of the other group [student] is in, or null.
  String? otherGroupOf(GroupCandidate student) =>
      student.groupId == groupId ? null : load.value?.group(student.groupId)?.name;

  /// Ticked students who leave another group when this is saved.
  List<GroupCandidate> get moving => [
        for (final s in _picker.picked)
          if (otherGroupOf(s) != null) s,
      ];

  bool get canSave => name.trim().isNotEmpty && !save.running;
  String? get nameError => save.fieldError('name');
  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    save.dispose();
    super.dispose();
  }
}
