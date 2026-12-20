// AOS26: A-10 One competition (ticket #13): its details and this academy's
// own registrations, paid or not, with the slot. Register (#14). Pay for
// chosen unpaid entries through a Razorpay link, move an entry's slot, or
// withdraw an unpaid one until registration closes (#15).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

class CompetitionViewModel extends ChangeNotifier with SearchQuery {
  CompetitionViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.competitionId,
  }) : _competitions = competitionsRepository {
    load = ScreenLoader<CompetitionEntries>(
      () => _competitions.getEntries(competitionId),
      reloadOn: _competitions,
    );
    pay = Command1<PayLink, List<int>>((ids) => _competitions.payAndOpen(competitionId, ids));
    moveSlot = Command1<void, ({int registrationId, int slot})>(
      (m) => _competitions.moveSlot(competitionId, m.registrationId, m.slot),
    );
    moveSlots = Command1<int, ({List<int> registrationIds, int slot})>(_moveSlots);
    withdraw = Command1<void, int>((id) => _competitions.withdraw(competitionId, id));
  }

  final CompetitionsRepository _competitions;
  final int competitionId;

  late final ScreenLoader<CompetitionEntries> load;

  /// Pay for the chosen unpaid entries: opens the Razorpay link over the app.
  late final Command1<PayLink, List<int>> pay;
  late final Command1<void, ({int registrationId, int slot})> moveSlot;
  late final Command1<int, ({List<int> registrationIds, int slot})> moveSlots;
  late final Command1<void, int> withdraw;

  Set<int>? _selectedForMove;
  bool? _moveMode;

  Set<int> get _selectedIds => _selectedForMove ??= {};
  bool get moveMode => _moveMode ?? false;
  Set<int> get selectedForMove => Set.unmodifiable(_selectedIds);

  List<Registration> get movableRegistrations {
    final comp = entries?.competition;
    if (comp == null) return const [];
    return [
      for (final r in registrations)
        if (r.canMove(comp)) r,
    ];
  }

  void startMoveMode([int? initialId]) {
    _moveMode = true;
    if (initialId != null) _selectedIds.add(initialId);
    notifyListeners();
  }

  void toggleMoveSelection(int registrationId) {
    _moveMode = true;
    if (!_selectedIds.remove(registrationId)) _selectedIds.add(registrationId);
    notifyListeners();
  }

  void selectAllMovable() {
    _moveMode = true;
    _selectedIds
      ..clear()
      ..addAll(movableRegistrations.map((r) => r.id));
    notifyListeners();
  }

  void clearMoveSelection() {
    _moveMode = false;
    _selectedIds.clear();
    notifyListeners();
  }

  Future<Result<int>> _moveSlots(({List<int> registrationIds, int slot}) req) async {
    final byId = {for (final r in entries?.registrations ?? const <Registration>[]) r.id: r};
    var moved = 0;
    for (final id in req.registrationIds) {
      final reg = byId[id];
      if (reg != null && reg.slot == req.slot) continue;
      final res = await _competitions.moveSlot(competitionId, id, req.slot);
      if (res is Failure<void>) {
        return Result.failure(res.error);
      }
      moved++;
    }
    _moveMode = false;
    _selectedIds.clear();
    notifyListeners();
    return Result.ok(moved);
  }

  /// This academy's unpaid entries, the ones Pay can choose from.
  List<Registration> get unpaid => entries?.unpaid ?? const [];

  CompetitionEntries? get entries => load.value;

  List<Registration> get registrations => [
        for (final r in entries?.registrations ?? const <Registration>[])
          if (matchesStudentQuery(r.studentName, r.rollNo, searchQuery)) r,
      ];

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
