// AOS26: A-11 Register students for a competition (ticket #14). Tick
// students (level chips, already registered ones greyed out), pick one slot
// for all with a change per student, see fee x count, then register. At fee
// 0 there is no payment step. Works with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/repositories/groups/groups_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';
import '../../core/student_picker.dart';

/// What Register did: the [paymentId] whose link has opened, or null and the
/// [message] to show instead.
typedef RegisterOutcome = ({RegisterResult saved, int? paymentId, String message});

class RegisterStudentsViewModel extends ChangeNotifier with SearchQuery {
  RegisterStudentsViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.competitionId,
    this._groupsRepository,
  }) : _competitions = competitionsRepository {
    load = ScreenLoader<RegisterChoices>(_load);
    register = Command1<RegisterOutcome, bool>(_register);
    _pay = Command1<PayLink, List<int>>((ids) => _competitions.payAndOpen(competitionId, ids));
  }

  final CompetitionsRepository _competitions;
  final GroupsRepository? _groupsRepository;

  /// The academy's groups (AD-39), or null when they didn't load.
  GroupList? _groups;

  final int competitionId;

  late final ScreenLoader<RegisterChoices> load;

  /// Registers the ticked students; true also opens the payment link for the
  /// new entries (#15), when there is a fee.
  late final Command1<RegisterOutcome, bool> register;
  late final Command1<PayLink, List<int>> _pay;

  Future<Result<RegisterChoices>> _load() async {
    final (choices, groups) = await (
      _competitions.getStudentsToRegister(competitionId),
      _groupsRepository?.groupsIfAny() ?? Future<GroupList?>.value(),
    ).wait;
    _groups = groups ?? _groups;
    return choices;
  }

  bool _saved = false;
  bool _disposed = false;

  /// Ticked students who are not registered yet: leaving asks first (#117).
  bool get unsaved => count > 0 && !_saved;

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
    groupOf: (s) => _groups?.groupIdOf(s.id),
    canPick: (s) => !s.registered,
    query: () => searchQuery,
  );

  /// The level chip that is on, or null for every level.
  int? get level => _picker.level;

  void chooseLevel(int? level) {
    _picker.chooseLevel(level);
    notifyListeners();
  }

  /// The group that is on (AD-39), or null for every student.
  int? get group => _picker.group;

  /// Empty while the academy has no groups.
  List<LevelChoice> get groupChoices => _groups?.choices ?? const [];

  void chooseGroup(int? groupId) {
    _picker.chooseGroup(groupId);
    notifyListeners();
  }

  /// The students under the level chip, the group and the search. Ticks are kept when either changes.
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

  /// Whether there is anyone to tick under the filters, and whether all are.
  bool get canPickShown => _picker.shownPickable.isNotEmpty;
  bool get allShownPicked => _picker.allShownPicked;

  /// Ticks everyone shown who isn't registered yet, or unticks them when all are.
  void toggleAllShown() {
    _picker.toggleAllShown();
    _ownSlot.removeWhere((id, _) => !_picker.isPicked(id));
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

  Future<Result<RegisterOutcome>> _register(bool payNow) async {
    final entries = [
      for (final id in _picker.ids) (studentId: id, slot: slotOf(id)!),
    ];
    final RegisterResult saved;
    switch (await _competitions.register(competitionId, entries)) {
      case Failure(:final error):
        return Result.failure(error);
      case Ok(:final value):
        saved = value;
        _saved = true;
    }
    final who = '${plural(saved.count, 'student')} registered.';
    // The screen was closed meanwhile: no payment page out of nowhere.
    if (!payNow || saved.free || _disposed) {
      final note = saved.unpaidNote;
      return Result.ok((saved: saved, paymentId: null, message: note == null ? who : '$who $note'));
    }
    await _pay.execute(saved.registrationIds);
    return Result.ok(switch (_pay.result) {
      Ok(value: final link) => (saved: saved, paymentId: link.paymentId, message: who),
      // Registered, but the link didn't open: they can pay from the competition.
      _ => (saved: saved, paymentId: null, message: '$who ${_pay.errorMessage ?? ''} You can pay from the competition.'),
    });
  }

  @override
  void dispose() {
    _disposed = true;
    register.dispose();
    _pay.dispose();
    load.dispose();
    super.dispose();
  }
}
