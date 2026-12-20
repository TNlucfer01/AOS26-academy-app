// AOS26: A-10 One competition (ticket #13): its details and this academy's
// own registrations, paid or not, with the slot. Register (#14). Pay for
// chosen unpaid entries through a Razorpay link, move an entry's slot, or
// withdraw an unpaid one until registration closes (#15).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/ui/search_box.dart';

class CompetitionViewModel extends ChangeNotifier {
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
    withdraw = Command1<void, int>((id) => _competitions.withdraw(competitionId, id));
  }

  final CompetitionsRepository _competitions;
  final int competitionId;

  late final ScreenLoader<CompetitionEntries> load;

  /// Pay for the chosen unpaid entries: opens the Razorpay link over the app.
  late final Command1<PayLink, List<int>> pay;
  late final Command1<void, ({int registrationId, int slot})> moveSlot;
  late final Command1<void, int> withdraw;

  /// This academy's unpaid entries, the ones Pay can choose from.
  List<Registration> get unpaid => entries?.unpaid ?? const [];

  CompetitionEntries? get entries => load.value;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void search(String text) {
    if (text == _searchQuery) return;
    _searchQuery = text;
    notifyListeners();
  }

  List<Registration> get registrations => [
        for (final r in entries?.registrations ?? const <Registration>[])
          if (matchesStudentQuery(r.studentName, r.rollNo, _searchQuery)) r,
      ];

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
