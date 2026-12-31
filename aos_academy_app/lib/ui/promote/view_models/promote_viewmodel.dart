// AOS26: the Promote tab (ticket #21): every student with their marks, and
// filters for marks, several tests and one level. The owner ticks students
// and taps Promote, which opens the one Promote sheet (show_quick_promote.dart).
// The system never promotes on its own (D-6).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/academy_changes.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';
import '../../core/student_picker.dart';

class PromoteViewModel extends ChangeNotifier with SearchQuery {
  PromoteViewModel({required StudentsRepository studentsRepository}) : _students = studentsRepository {
    load = ScreenLoader<PromoteList>(() => _students.getPromoteList(_filter), reloadOn: _students.when(const {Fact.students, Fact.assessments}));
  }

  final StudentsRepository _students;

  late final ScreenLoader<PromoteList> load;

  /// The marks the Marks filter offers: at least this average accuracy %.
  static const marksChoices = [50, 60, 70, 80, 90];

  /// Pre-level and Level 1 to 8.
  final List<LevelChoice> levelChoices = [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))];

  PromoteFilter _filter = const PromoteFilter();
  PromoteFilter get filter => _filter;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  List<PromoteStudent> get _allStudents => load.value?.students ?? const [];
  late final _picker = StudentPicker<PromoteStudent>(
    all: () => _allStudents,
    idOf: (s) => s.id,
    nameOf: (s) => s.name,
    rollNoOf: (s) => s.rollNo,
    canPick: (s) => s.canPromote,
    query: () => searchQuery,
  );

  List<PromoteStudent> get students => _picker.shown;
  List<PromoteTest> get tests => load.value?.tests ?? const [];

  List<PromoteTest> get testsNewestFirst {
    final list = [...tests];
    list.sort((a, b) {
      if (a.sentAt == null && b.sentAt == null) return 0;
      if (a.sentAt == null) return 1;
      if (b.sentAt == null) return -1;
      return b.sentAt!.compareTo(a.sentAt!);
    });
    return list;
  }

  /// The ticked students, by id, in list order (including any hidden by search).
  List<PromoteStudent> get ticked => _picker.picked;

  List<PromoteStudent> get eligibleStudents => _picker.shownPickable;

  bool get allVisibleTicked => _picker.allShownPicked;

  bool isTicked(int id) => _picker.isPicked(id);

  void toggle(PromoteStudent student) {
    if (!student.canPromote) return;
    _picker.toggle(student.id);
    notifyListeners();
  }

  void toggleAllVisible() {
    if (eligibleStudents.isEmpty) return;
    _picker.toggleAllShown();
    notifyListeners();
  }

  void clearTicks() {
    if (_picker.ids.isEmpty) return;
    _picker.clear();
    notifyListeners();
  }

  /// Tapping the chosen level again clears it.
  void chooseLevel(int level) => _apply(_filter.copyWith(level: () => level == _filter.level ? null : level));

  /// null shows every student.
  void chooseMarks(int? minAccuracy) => _apply(_filter.copyWith(minAccuracy: () => minAccuracy));

  void toggleTest(int assessmentId) {
    final next = {..._filter.assessmentIds};
    if (!next.remove(assessmentId)) next.add(assessmentId);
    _apply(_filter.copyWith(assessmentIds: next));
  }

  void setTests(Set<int> assessmentIds) => _apply(_filter.copyWith(assessmentIds: Set.unmodifiable(assessmentIds)));

  void clearFilters() => _apply(const PromoteFilter());

  void _apply(PromoteFilter next) {
    _filter = next;
    notifyListeners();
    load.execute();
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
