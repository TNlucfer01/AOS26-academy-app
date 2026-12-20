// AOS26: the academy's plan from the backend. The server reads only the
// signed-in academy's plan (#2).

import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../notify_on_ok.dart';
import 'plan_repository.dart';

class PlanRepositoryRemote extends PlanRepository with NotifyOnOk {
  PlanRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<PlanPage>> getPlan() => _api.getPlan();
}
