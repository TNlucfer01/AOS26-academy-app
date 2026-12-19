// AOS26: A-10 One competition (ticket #13): its details and this academy's
// own registrations, paid or not, with the slot. Register (#14). Pay for
// chosen unpaid entries through a Razorpay link, move an entry's slot, or
// withdraw an unpaid one until registration closes (#15).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class CompetitionViewModel extends ChangeNotifier {
  CompetitionViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.competitionId,
  }) : _competitions = competitionsRepository {
    load = Command0<void>(_load)..execute();
    pay = Command1<PayLink, List<int>>((ids) => _competitions.payAndOpen(competitionId, ids));
    moveSlot = Command1<void, ({int registrationId, int slot})>(
      (m) => _competitions.moveSlot(competitionId, m.registrationId, m.slot),
    );
    withdraw = Command1<void, int>((id) => _competitions.withdraw(competitionId, id));
    _competitions.addListener(_reload);
  }

  final CompetitionsRepository _competitions;
  final int competitionId;

  late final Command0<void> load;

  /// Pay for the chosen unpaid entries: opens the Razorpay link over the app.
  late final Command1<PayLink, List<int>> pay;
  late final Command1<void, ({int registrationId, int slot})> moveSlot;
  late final Command1<void, int> withdraw;

  /// This academy's unpaid entries, the ones Pay can choose from.
  List<Registration> get unpaid => [
        for (final r in _entries?.registrations ?? const <Registration>[])
          if (!r.paid) r,
      ];

  /// Why the last action failed, in the server's words (for example, after
  /// registration closes).
  String? actionError(Command<Object?> command) => command.errorMessage;

  CompetitionEntries? _entries;
  CompetitionEntries? get entries => _entries;

  String? get loadError => load.errorMessage;

  void _reload() => load.execute();

  Future<Result<void>> _load() async {
    final result = await _competitions.getEntries(competitionId);
    if (result case Ok(:final value)) {
      _entries = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _competitions.removeListener(_reload);
    super.dispose();
  }
}
