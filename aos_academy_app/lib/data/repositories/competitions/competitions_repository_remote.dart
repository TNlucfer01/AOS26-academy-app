// AOS26: CompetitionsRepository on the backend's academy routes.

import '../../../domain/models/competition.dart';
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

  /// Tells the listening screens to reload after a change that worked.
  Future<Result<T>> _changed<T>(Future<Result<T>> call) async {
    final result = await call;
    if (result is Ok<T>) notifyListeners();
    return result;
  }
}
