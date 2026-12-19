// AOS26: A-10 One competition (ticket #13): its details and this academy's
// own registrations, paid or not, with the slot. Register (#14). Pay for
// chosen unpaid entries through a Razorpay link, move an entry's slot, or
// withdraw an unpaid one until registration closes (#15).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../data/services/external_link_service.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class CompetitionViewModel extends ChangeNotifier {
  CompetitionViewModel({
    required CompetitionsRepository competitionsRepository,
    required ExternalLinkService links,
    required this.competitionId,
  })  : _competitions = competitionsRepository,
        _links = links {
    load = Command0<void>(_load)..execute();
    pay = Command1<PayLink, List<int>>((ids) => openPayLink(_competitions, _links, competitionId, ids));
    moveSlot = Command1<void, ({int registrationId, int slot})>(
      (m) => _competitions.moveSlot(competitionId, m.registrationId, m.slot),
    );
    withdraw = Command1<void, int>((id) => _competitions.withdraw(competitionId, id));
    _competitions.addListener(_reload);
  }

  final CompetitionsRepository _competitions;
  final ExternalLinkService _links;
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
  String? actionError(Command<Object?> command) => switch (command.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  CompetitionEntries? _entries;
  CompetitionEntries? get entries => _entries;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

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

/// Opens one payment link for [registrationIds] and shows it over the app
/// (#15). Shared by the competition and the Register screen.
Future<Result<PayLink>> openPayLink(
  CompetitionsRepository competitions,
  ExternalLinkService links,
  int competitionId,
  List<int> registrationIds,
) async {
  final result = await competitions.pay(competitionId, registrationIds);
  if (result case Ok(:final value)) {
    final opened = await links.openOverApp(value.url);
    if (!opened) {
      return const Result.failure(
        ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
      );
    }
  }
  return result;
}
