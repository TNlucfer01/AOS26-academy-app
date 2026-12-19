// AOS26: A-06 Students (ticket #8): the academy's students as flat rows, with
// search and level and status chips (AD-3). The server filters; the chips'
// status words come from the server too. Approve on a waiting row (#9).
// Press and hold picks rows for Change level (#12).

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';
import '../../../utils/result.dart';
import '../../change_level/view_models/change_level_viewmodel.dart';

class StudentsViewModel extends ChangeNotifier {
  StudentsViewModel({required StudentsRepository studentsRepository, this.searchDelay = const Duration(milliseconds: 350)})
      : _students = studentsRepository {
    load = Command0<void>(_load)..execute();
    approve = Command1<SavedStudent, int>(_students.approveStudent);
    _students.addListener(_reload);
  }

  final StudentsRepository _students;

  /// How long typing must pause before the search is sent.
  final Duration searchDelay;

  late final Command0<void> load;

  /// Approve a waiting student (#9): the login is shown once.
  late final Command1<SavedStudent, int> approve;

  /// The refusal from the last Approve, with its ways out.
  ApiException? get approveError => approve.apiError;

  ({String message, List<String> offers})? get approveRefusal {
    final e = approveError;
    return e == null ? null : (message: e.message, offers: e.offers);
  }

  final Set<int> _selected = {};

  /// The rows picked for Change level (#12), by student id.
  Set<int> get selected => Set.unmodifiable(_selected);

  /// True while rows are being picked: a tap then picks or drops a row.
  bool get selecting => _selected.isNotEmpty;

  /// Press and hold a row to start picking; tap more rows to add them.
  void toggleSelected(int studentId) {
    if (!_selected.remove(studentId)) _selected.add(studentId);
    notifyListeners();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  /// The Change level sheet for the picked rows.
  ChangeLevelViewModel changeLevelForSelected() =>
      ChangeLevelViewModel(studentsRepository: _students, studentIds: _selected.toList()..sort());

  /// A student was added or approved somewhere: show the list as it is now.
  void _reload() => load.execute();

  StudentFilter _filter = const StudentFilter();
  StudentFilter get filter => _filter;

  StudentList? _list;
  List<Student> get students => _list?.students ?? const [];
  List<StatusChoice> get statusChoices => _list?.statusChoices ?? const [];

  /// Pre-level and Level 1 to 8, worded by the server.
  List<LevelChoice> get levelChoices => _list?.levelChoices ?? const [];
  bool get loaded => _list != null;

  String? get loadError => load.errorMessage;

  Timer? _debounce;

  void search(String text) {
    _debounce?.cancel();
    _debounce = Timer(searchDelay, () => _apply(StudentFilter(search: text, level: _filter.level, status: _filter.status)));
  }

  /// Tapping the chosen level again clears it.
  void chooseLevel(int? level) =>
      _apply(StudentFilter(search: _filter.search, level: level == _filter.level ? null : level, status: _filter.status));

  void chooseStatus(String? status) => _apply(
        StudentFilter(search: _filter.search, level: _filter.level, status: status == _filter.status ? null : status),
      );

  void _apply(StudentFilter next) {
    _filter = next;
    notifyListeners();
    load.execute();
  }

  Future<Result<void>> _load() async {
    while (true) {
      final asked = _filter;
      final result = await _students.getStudents(asked);
      // The chips or search changed while this answer was on its way: ask
      // again, so the list always matches what the screen shows chosen.
      if (!identical(asked, _filter)) continue;
      if (result case Ok(:final value)) {
        _list = value;
        notifyListeners();
      }
      return switch (result) {
        Ok() => const Result.ok(null),
        Failure(:final error) => Result.failure(error),
      };
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _students.removeListener(_reload);
    super.dispose();
  }
}
