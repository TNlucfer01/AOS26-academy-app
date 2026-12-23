// AOS26: competitions and this academy's entries (ticket #13 onward). The
// screens listen and reload after a registration, payment or withdrawal.
// Competitions keep working with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';
import '../payments/payments_repository.dart';

class CompetitionsRepository extends ChangeNotifier with NotifyOnOk {
  CompetitionsRepository({required ApiClient apiClient, required PaymentsRepository paymentsRepository})
      : _api = apiClient,
        _payments = paymentsRepository {
    // A finished payment changes which entries are paid.
    _payments.addListener(notifyListeners);
  }

  final ApiClient _api;
  final PaymentsRepository _payments;

  /// Open competitions, and later ones this academy has entries in.
  Future<Result<List<Competition>>> getCompetitions() => _api.getCompetitions();

  /// One competition with this academy's own registrations.
  Future<Result<CompetitionEntries>> getEntries(int competitionId) => _api.getCompetitionEntries(competitionId);

  /// Released competition results for this academy.
  Future<Result<CompetitionResults>> getResults(int competitionId) => _api.getCompetitionResults(competitionId);

  /// The Register screen's students (#14), already registered ones marked.
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) =>
      _api.getStudentsToRegister(competitionId);

  /// Register students with their slots (#14). Listening screens reload.
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries) =>
      notifyOnOk(_api.registerStudents(competitionId, entries));

  /// Opens one payment link for these unpaid entries (#15).
  Future<Result<PayLink>> pay(int competitionId, List<int> registrationIds) =>
      _api.payEntries(competitionId, registrationIds);

  /// Creates a payment link and opens it over the app (#15).
  Future<Result<PayLink>> payAndOpen(int competitionId, List<int> registrationIds) async {
    final result = await pay(competitionId, registrationIds);
    if (result case Ok(:final value)) {
      final opened = await _payments.openLink(value.paymentId, value.url);
      if (opened case Failure(:final error)) return Result.failure(error);
    }
    return result;
  }

  /// Moves an entry to another slot, until registration closes (#15).
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) =>
      notifyOnOk(_api.moveSlot(competitionId, registrationId, slot));

  /// Withdraws an unpaid entry, until registration closes (#15).
  Future<Result<void>> withdraw(int competitionId, int registrationId) =>
      notifyOnOk(_api.withdrawEntry(competitionId, registrationId));

  @override
  void dispose() {
    _payments.removeListener(notifyListeners);
    super.dispose();
  }
}
