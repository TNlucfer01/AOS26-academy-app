// AOS26: CompetitionsRepository on the backend's academy routes.

import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';
import '../payments/payments_repository.dart';
import 'competitions_repository.dart';

class CompetitionsRepositoryRemote extends CompetitionsRepository with NotifyOnOk {
  CompetitionsRepositoryRemote({required ApiClient apiClient, required PaymentsRepository paymentsRepository})
      : _api = apiClient,
        _payments = paymentsRepository {
    // A finished payment changes which entries are paid.
    _payments.addListener(notifyListeners);
  }

  final ApiClient _api;
  final PaymentsRepository _payments;

  @override
  Future<Result<List<Competition>>> getCompetitions() => _api.getCompetitions();

  @override
  Future<Result<CompetitionEntries>> getEntries(int competitionId) => _api.getCompetitionEntries(competitionId);

  @override
  Future<Result<CompetitionResults>> getResults(int competitionId) => _api.getCompetitionResults(competitionId);

  @override
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) =>
      _api.getStudentsToRegister(competitionId);

  @override
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries) =>
      notifyOnOk(_api.registerStudents(competitionId, entries));

  @override
  Future<Result<PayLink>> pay(int competitionId, List<int> registrationIds) =>
      _api.payEntries(competitionId, registrationIds);

  @override
  Future<Result<PayLink>> payAndOpen(int competitionId, List<int> registrationIds) async {
    final result = await pay(competitionId, registrationIds);
    if (result case Ok(:final value)) {
      final opened = await _payments.openLink(value.paymentId, value.url);
      if (opened case Failure(:final error)) return Result.failure(error);
    }
    return result;
  }

  @override
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) =>
      notifyOnOk(_api.moveSlot(competitionId, registrationId, slot));

  @override
  Future<Result<void>> withdraw(int competitionId, int registrationId) =>
      notifyOnOk(_api.withdrawEntry(competitionId, registrationId));

  @override
  void dispose() {
    _payments.removeListener(notifyListeners);
    super.dispose();
  }
}
