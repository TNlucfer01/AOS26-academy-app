// AOS26: A-11 Register students for a competition (ticket #14). Tick
// students (level chips, already registered ones greyed out), pick one slot
// for all with a change per student, see fee x count, then register. At fee
// 0 there is no payment step. Works with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../data/services/external_link_service.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../competitions/view_models/competition_viewmodel.dart';

class RegisterStudentsViewModel extends ChangeNotifier {
  RegisterStudentsViewModel({
    required CompetitionsRepository competitionsRepository,
    required ExternalLinkService links,
    required this.competitionId,
  })  : _competitions = competitionsRepository,
        _links = links {
    load = Command0<void>(_load)..execute();
    register = Command0<RegisterResult>(_register);
    pay = Command1<PayLink, List<int>>((ids) => openPayLink(_competitions, _links, competitionId, ids));
  }

  final CompetitionsRepository _competitions;
  final ExternalLinkService _links;

  /// After Register and pay (#15): the link for the new entries.
  late final Command1<PayLink, List<int>> pay;

  /// Why the payment link didn't open, in the server's words.
  String? get payError => switch (pay.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };
  final int competitionId;

  late final Command0<void> load;
  late final Command0<RegisterResult> register;

  RegisterChoices? _choices;
  Competition? get competition => _choices?.competition;
  List<LevelChoice> get levelChoices => _choices?.levelChoices ?? const [];
  List<CompetitionSlot> get slots => competition?.slots ?? const [];

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  /// The refusal from the last Register, in the server's words.
  ApiException? get registerError => switch (register.error) {
        final ApiException e => e,
        _ => null,
      };

  int? _level;

  /// The level chip that is on, or null for every level.
  int? get level => _level;

  void chooseLevel(int? level) {
    _level = _level == level ? null : level;
    notifyListeners();
  }

  /// The students under the level chip. Ticks are kept when the chip changes.
  List<StudentToRegister> get students => [
        for (final s in _choices?.students ?? const <StudentToRegister>[])
          if (_level == null || s.level == _level) s,
      ];

  int? _slotForAll;

  /// The slot every ticked student sits in unless changed for one of them.
  int? get slotForAll => _slotForAll ?? (slots.isEmpty ? null : slots.first.hour);

  final Map<int, int?> _ticked = {}; // student id -> own slot, or null for slotForAll

  bool isTicked(int studentId) => _ticked.containsKey(studentId);

  int? slotOf(int studentId) => _ticked[studentId] ?? slotForAll;

  void toggle(StudentToRegister student) {
    if (student.registered) return;
    if (_ticked.containsKey(student.id)) {
      _ticked.remove(student.id);
    } else {
      _ticked[student.id] = null;
    }
    register.clearResult();
    notifyListeners();
  }

  /// One slot for all: also resets any per-student change.
  void chooseSlotForAll(int hour) {
    _slotForAll = hour;
    for (final id in _ticked.keys.toList()) {
      _ticked[id] = null;
    }
    notifyListeners();
  }

  void chooseSlotFor(int studentId, int hour) {
    if (!_ticked.containsKey(studentId)) return;
    _ticked[studentId] = hour == slotForAll ? null : hour;
    notifyListeners();
  }

  int get count => _ticked.length;

  /// Fee x count, in paise.
  int get totalPaise => count * (competition?.feePerStudentPaise ?? 0);

  bool get free => competition?.free ?? false;

  bool get canRegister => count > 0 && (competition?.canRegister ?? false) && !register.running;

  Future<Result<void>> _load() async {
    final result = await _competitions.getStudentsToRegister(competitionId);
    if (result case Ok(:final value)) {
      _choices = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  Future<Result<RegisterResult>> _register() {
    final entries = [
      for (final id in _ticked.keys) (studentId: id, slot: slotOf(id)!),
    ];
    return _competitions.register(competitionId, entries);
  }
}
