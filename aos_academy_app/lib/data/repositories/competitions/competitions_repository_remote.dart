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
}
