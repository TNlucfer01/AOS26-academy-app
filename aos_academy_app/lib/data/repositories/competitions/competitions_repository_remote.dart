// AOS26: CompetitionsRepository on the backend's academy routes.

import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import 'competitions_repository.dart';

class CompetitionsRepositoryRemote extends CompetitionsRepository {
  CompetitionsRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<List<Competition>>> getCompetitions() => _api.getCompetitions();

  @override
  Future<Result<CompetitionEntries>> getEntries(int competitionId) => _api.getCompetitionEntries(competitionId);

  @override
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) =>
      _api.getStudentsToRegister(competitionId);

  @override
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries) =>
      _changed(_api.registerStudents(competitionId, entries));

  @override
  Future<Result<PayLink>> pay(int competitionId, List<int> registrationIds) =>
      _api.payEntries(competitionId, registrationIds);

  @override
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) =>
      _changed(_api.moveSlot(competitionId, registrationId, slot));

  @override
  Future<Result<void>> withdraw(int competitionId, int registrationId) =>
      _changed(_api.withdrawEntry(competitionId, registrationId));

  @override
  void paymentSettled() => notifyListeners();

  /// Tells the listening screens to reload after a change that worked.
  Future<Result<T>> _changed<T>(Future<Result<T>> call) async {
    final result = await call;
    if (result is Ok<T>) notifyListeners();
    return result;
  }
}
