// AOS26: A-11 Register students for a competition (ticket #14). Tick
// students (level chips, already registered ones greyed out), pick one slot
// for all with a change per student, see fee x count, then register. At fee
// 0 there is no payment step. Works with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';
import '../../core/student_picker.dart';

class RegisterStudentsViewModel extends ChangeNotifier with SearchQuery {
  RegisterStudentsViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.competitionId,
  }) : _competitions = competitionsRepository {
    load = ScreenLoader<RegisterChoices>(() => _competitions.getStudentsToRegister(competitionId));
    register = Command0<RegisterResult>(_register);
    pay = Command1<PayLink, List<int>>((ids) => _competitions.payAndOpen(competitionId, ids));
  }

  final CompetitionsRepository _competitions;

  /// After Register and pay (#15): the link for the new entries.
  late final Command1<PayLink, List<int>> pay;

  /// Why the payment link didn't open, in the server's words.
  String? get payError => pay.errorMessage;
  final int competitionId;

  late final ScreenLoader<RegisterChoices> load;
  late final Command0<RegisterResult> register;

  RegisterChoices? get _choices => load.value;
  Competition? get competition => _choices?.competition;
  List<LevelChoice> get levelChoices => _choices?.levelChoices ?? const [];
  List<CompetitionSlot> get slots => competition?.slots ?? const [];

  String? get loadError => load.errorMessage;

  /// The refusal from the last Register, in the server's words.
  ApiException? get registerError => register.apiError;

  int _step = 0;

  /// Current step in the 3-step flow: 0 = Level and slot, 1 = Students, 2 = Pay.
  int get step => _step;

  void nextStep() {
    if (_step < 2) {
      _step += 1;
      notifyListeners();
    }
  }

  void previousStep() {
    if (_step > 0) {
      _step -= 1;
      notifyListeners();
    }
  }

  late final _picker = StudentPicker<StudentToRegister>(
    all: () => _choices?.students ?? const [],
    idOf: (s) => s.id,
    nameOf: (s) => s.name,
    rollNoOf: (s) => s.rollNo,
    levelOf: (s) => s.level,
    canPick: (s) => !s.registered,
    query: () => searchQuery,
  );

  /// The level chip that is on, or null for every level.
  int? get level => _picker.level;

  void chooseLevel(int? level) {
    _picker.chooseLevel(level);
    notifyListeners();
  }

  /// The students under the level chip and search. Ticks are kept when either changes.
  List<StudentToRegister> get students => _picker.shown;

  int? _slotForAll;

  /// The slot every ticked student sits in unless changed for one of them.
  int? get slotForAll => _slotForAll ?? (slots.isEmpty ? null : slots.first.hour);

  /// Students given a slot of their own; the others sit in [slotForAll].
  final Map<int, int> _ownSlot = {};

  bool isTicked(int studentId) => _picker.isPicked(studentId);

  int? slotOf(int studentId) => _ownSlot[studentId] ?? slotForAll;

  void toggle(StudentToRegister student) {
    if (student.registered) return;
    _picker.toggle(student.id);
    _ownSlot.remove(student.id);
    register.clearResult();
    notifyListeners();
  }

  /// One slot for all: also resets any per-student change.
  void chooseSlotForAll(int hour) {
    _slotForAll = hour;
    _ownSlot.clear();
    notifyListeners();
  }

  void chooseSlotFor(int studentId, int hour) {
    if (!isTicked(studentId)) return;
    if (hour == slotForAll) {
      _ownSlot.remove(studentId);
    } else {
      _ownSlot[studentId] = hour;
    }
    notifyListeners();
  }

  int get count => _picker.ids.length;

  /// All picked students across every level.
  List<StudentToRegister> get selectedStudents => _picker.picked;

  /// Fee x count, in paise.
  int get totalPaise => competition?.feeTotal(count) ?? 0;

  bool get free => competition?.free ?? false;

  bool get canRegister => count > 0 && (competition?.canRegister ?? false) && !register.running;

  Future<Result<RegisterResult>> _register() {
    final entries = [
      for (final id in _picker.ids) (studentId: id, slot: slotOf(id)!),
    ];
    return _competitions.register(competitionId, entries);
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
