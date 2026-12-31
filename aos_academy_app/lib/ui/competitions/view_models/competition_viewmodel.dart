// AOS26: A-10 One competition (ticket #13): its details and this academy's
// own registrations, paid or not, with the slot. Register (#14). Pay for
// chosen unpaid entries through a Razorpay link, move an entry's slot, or
// withdraw an unpaid one until registration closes (#15). While the exam is
// on, the exam day list (AD-37).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/academy_changes.dart';
import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/external_link_service.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/exam_day.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/whatsapp.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';
import '../../core/student_picker.dart';

class CompetitionViewModel extends ChangeNotifier with SearchQuery {
  CompetitionViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.competitionId,
    this._links,
  }) : _competitions = competitionsRepository {
    load = ScreenLoader<CompetitionEntries>(_fetch, reloadOn: _competitions.when(const {Fact.entries, Fact.students}));
    pay = Command1<PayLink, List<int>>((ids) => _competitions.payAndOpen(competitionId, ids));
    moveSlot = Command1<void, ({int registrationId, int slot})>(
      (m) => _competitions.moveSlot(competitionId, m.registrationId, m.slot),
    );
    moveSlots = Command1<int, ({List<int> registrationIds, int slot})>(_moveSlots);
    withdraw = Command1<void, int>((id) => _competitions.withdraw(competitionId, id));
  }

  final CompetitionsRepository _competitions;
  final int competitionId;
  final ExternalLinkService? _links;

  ExamDay? _examDay;

  /// Who has started and who hasn't, while the exam is on (AD-37); else null.
  ExamDay? get examDay => _examDay;

  Future<Result<CompetitionEntries>> _fetch() async {
    final entries = await _competitions.getEntries(competitionId);
    if (entries case Ok(:final value)) {
      if (value.competition.status != CompetitionStatus.examLive) {
        _examDay = null;
      } else if (await _competitions.getExamDay(competitionId) case Ok(value: final day)) {
        _examDay = day; // on a failure the last one stays, and the entries still show
      }
    }
    return entries;
  }

  /// Opens the phone's dialler with [number] filled in.
  Future<bool> call(String number) async => await _links?.open(phoneLink(number)) ?? false;

  late final ScreenLoader<CompetitionEntries> load;

  /// Pay for the chosen unpaid entries: opens the Razorpay link over the app.
  late final Command1<PayLink, List<int>> pay;
  late final Command1<void, ({int registrationId, int slot})> moveSlot;
  late final Command1<int, ({List<int> registrationIds, int slot})> moveSlots;
  late final Command1<void, int> withdraw;

  /// The entries picked for Move slots.
  late final _picker = StudentPicker<Registration>(
    all: () => entries?.registrations ?? const [],
    idOf: (r) => r.id,
    nameOf: (r) => r.studentName,
    rollNoOf: (r) => r.rollNo,
    canPick: (r) => r.canMove(entries!.competition),
    query: () => searchQuery,
  );

  bool _moveMode = false;
  bool get moveMode => _moveMode;
  Set<int> get selectedForMove => _picker.ids;

  List<Registration> get movableRegistrations => _picker.shownPickable;

  void startMoveMode() {
    _moveMode = true;
    notifyListeners();
  }

  void toggleMoveSelection(int registrationId) {
    _moveMode = true;
    _picker.toggle(registrationId);
    notifyListeners();
  }

  /// Picks every entry shown; ones the search hides stay as they were.
  void selectAllMovable() {
    if (!_picker.allShownPicked) _picker.toggleAllShown();
    notifyListeners();
  }

  void clearMoveSelection() {
    _moveMode = false;
    _picker.clear();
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
    _picker.clear();
    notifyListeners();
    return Result.ok(moved);
  }

  /// This academy's unpaid entries, the ones Pay can choose from.
  List<Registration> get unpaid => entries?.unpaid ?? const [];

  CompetitionEntries? get entries => load.value;

  List<Registration> get registrations => _picker.shown;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
