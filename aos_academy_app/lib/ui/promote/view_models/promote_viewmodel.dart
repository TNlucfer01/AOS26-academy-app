// AOS26: the Promote tab (ticket #21): every student with their marks, and
// filters for marks, several tests and one level. The owner ticks students
// and taps Promote; each moves up one level with a reason. The system never
// promotes on its own (D-6).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/promote.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';
import 'promote_source.dart';

class PromoteViewModel extends ChangeNotifier with SearchQuery implements PromoteSource {
  PromoteViewModel({required StudentsRepository studentsRepository}) : _students = studentsRepository {
    load = ScreenLoader<PromoteList>(() => _students.getPromoteList(_filter), reloadOn: _students);
    promote = Command1<List<Promoted>, String>(_promote);
  }

  final StudentsRepository _students;

  late final ScreenLoader<PromoteList> load;

  /// Promote the ticked students with one reason.
  @override
  late final Command1<List<Promoted>, String> promote;

  /// The marks the Marks filter offers: at least this average accuracy %.
  static const marksChoices = [50, 60, 70, 80, 90];

  /// Pre-level and Level 1 to 8.
  final List<LevelChoice> levelChoices = [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))];

  PromoteFilter _filter = const PromoteFilter();
  PromoteFilter get filter => _filter;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  List<PromoteStudent> get _allStudents => load.value?.students ?? const [];
  List<PromoteStudent> get students => [
        for (final s in _allStudents)
          if (matchesStudentQuery(s.name, s.rollNo, searchQuery)) s,
      ];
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

  final Set<int> _ticked = {};

  /// The ticked students, by id, in list order (including any hidden by search).
  @override
  List<PromoteStudent> get ticked => [
        for (final s in _allStudents)
          if (_ticked.contains(s.id)) s,
      ];

  List<PromoteStudent> get eligibleStudents => [
        for (final s in students)
          if (s.canPromote) s,
      ];

  bool get allVisibleTicked {
    final eligible = eligibleStudents;
    return eligible.isNotEmpty && eligible.every((s) => _ticked.contains(s.id));
  }

  bool isTicked(int id) => _ticked.contains(id);

  void toggle(PromoteStudent student) {
    if (!student.canPromote) return;
    if (!_ticked.remove(student.id)) _ticked.add(student.id);
    notifyListeners();
  }

  void toggleAllVisible() {
    final eligible = eligibleStudents;
    if (eligible.isEmpty) return;
    if (allVisibleTicked) {
      for (final s in eligible) {
        _ticked.remove(s.id);
      }
    } else {
      for (final s in eligible) {
        _ticked.add(s.id);
      }
    }
    notifyListeners();
  }

  void clearTicks() {
    if (_ticked.isEmpty) return;
    _ticked.clear();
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

  ApiException? get promoteError => promote.apiError;
  @override
  Refusal? get refusal => promote.refusal;
  @override
  String? fieldError(String field) => promote.fieldError(field);

  Future<Result<List<Promoted>>> _promote(String reason) async {
    final ids = [for (final s in ticked) s.id];
    if (ids.isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'studentIds', message: 'Tick at least one student.'));
    }
    if (reason.trim().isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'reason', message: 'Say why they are promoted.'));
    }
    final result = await _students.promote(ids, reason: reason.trim());
    if (result is Ok<List<Promoted>>) {
      _ticked.clear();
      notifyListeners();
    }
    return result;
  }

  @override
  void dispose() {
    promote.dispose();
    load.dispose();
    super.dispose();
  }
}
