// AOS26: A-06 Students (ticket #8): the academy's students as flat rows, with
// search and level and status chips (AD-3). The server filters; the chips'
// status words come from the server too. Approve on a waiting row (#9).
// Press and hold picks rows for Change level (#12).

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/academy_changes.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/student_picker.dart';

class StudentsViewModel extends ChangeNotifier {
  StudentsViewModel({required StudentsRepository studentsRepository, this.searchDelay = const Duration(milliseconds: 350)})
      : _students = studentsRepository {
    load = ScreenLoader<StudentList>(
      () => _students.getStudents(_filter),
      reloadOn: _students.when(const {Fact.students}),
      onValue: _remember,
    );
    approve = Command1<SavedStudent, int>(_students.approveStudent);
  }

  final StudentsRepository _students;

  /// How long typing must pause before the search is sent.
  final Duration searchDelay;

  late final ScreenLoader<StudentList> load;

  /// Approve a waiting student (#9): the login is shown once.
  late final Command1<SavedStudent, int> approve;

  /// The refusal from the last Approve, with its ways out.
  ApiException? get approveError => approve.apiError;

  Refusal? get approveRefusal => approve.refusal;

  /// Where Approve sends the login, in words for its question. The server
  /// picks the channels (AD-35).
  Future<String> approveSendsTo(int studentId) async {
    final result = await _students.getStudent(studentId);
    if (result is! Ok<StudentPage>) return 'The login will be sent to the parent.';
    final StudentPage(:detail, :loginChannels) = result.value;
    final ways = [
      for (final c in loginChannels)
        if (detail.loginAddress(c) case final to?) '${c.inSentence} to $to',
    ];
    return ways.isEmpty
        ? 'There is nowhere saved to send the login, so it will not be sent. It shows once here.'
        : 'The login will be sent ${ways.join(' and ')}.';
  }

  /// Every row shown since picking began. The server filters the list, so a
  /// picked student can leave it and must still be here.
  final Map<int, Student> _seen = {};

  void _remember(StudentList list) {
    if (!selecting) _seen.clear();
    for (final s in list.students) {
      _seen[s.id] = s;
    }
  }

  late final _picker = StudentPicker<Student>(
    all: () => _seen.values.toList(),
    idOf: (s) => s.id,
    nameOf: (s) => s.name,
  );
  bool _selecting = false;

  /// The students picked for Promote and Change level (#12), including any
  /// the filters now hide.
  List<Student> get picked => _picker.picked;
  bool isPicked(int studentId) => _picker.isPicked(studentId);

  /// True while rows are being picked: a tap then picks or drops a row.
  bool get selecting => _selecting;

  /// Enters selection mode from the AppBar Select button.
  void startSelecting() {
    if (_selecting) return;
    _selecting = true;
    notifyListeners();
  }

  /// Press and hold a row to start picking; tap more rows to add them.
  void toggleSelected(int studentId) {
    _selecting = true;
    _picker.toggle(studentId);
    notifyListeners();
  }

  void clearSelection() {
    if (!_selecting) return;
    _selecting = false;
    _picker.clear();
    notifyListeners();
  }

  StudentFilter _filter = const StudentFilter();
  StudentFilter get filter => _filter;

  StudentList? get _list => load.value;
  List<Student> get students => _list?.students ?? const [];
  List<StatusChoice> get statusChoices => _list?.statusChoices ?? const [];

  /// Every student in the academy for the tab's title, or null before the
  /// list loads (or from an older server).
  int? get allCount => _list?.allCount;

  /// How many students wait for approval, whatever the search and level.
  int get waitingCount =>
      statusChoices.where((c) => c.value == StudentStatus.waitingApproval.wire).firstOrNull?.count ?? 0;

  /// Approve all (#200) shows while the list is narrowed to Waiting approval.
  bool get offersApproveAll =>
      !_selecting && _filter.status == StudentStatus.waitingApproval.wire && waitingCount > 1;

  /// Pre-level and Level 1 to 8, worded by the server.
  List<LevelChoice> get levelChoices => _list?.levelChoices ?? const [];
  bool get loaded => load.loaded;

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

  /// Shows only students waiting approval (Home's Needs you, A-07 · Waiting
  /// approvals). Keeps the search, drops the level so none are hidden.
  void showWaitingApproval() {
    final waiting = StudentStatus.waitingApproval.wire;
    if (_filter.status == waiting && _filter.level == null) return;
    _apply(StudentFilter(search: _filter.search, status: waiting));
  }

  /// Drops the search, the level and the status.
  void showAll() {
    _debounce?.cancel();
    _apply(const StudentFilter());
  }

  void _apply(StudentFilter next) {
    _filter = next;
    notifyListeners();
    load.execute();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    load.dispose();
    super.dispose();
  }
}
