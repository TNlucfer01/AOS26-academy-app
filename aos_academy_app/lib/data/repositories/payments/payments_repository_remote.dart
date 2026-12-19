// AOS26: PaymentsRepository on GET /api/academy/payments/:id.

import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../competitions/competitions_repository.dart';
import 'payments_repository.dart';

class PaymentsRepositoryRemote implements PaymentsRepository {
  PaymentsRepositoryRemote({required ApiClient apiClient, required CompetitionsRepository competitionsRepository})
      : _api = apiClient,
        _competitions = competitionsRepository;

  final ApiClient _api;
  final CompetitionsRepository _competitions;

  @override
  Future<Result<AcademyPayment>> getPayment(int id) async {
    final result = await _api.getPayment(id);
    if (result case Ok(:final value) when value.done && value.competitionId != null) {
      _competitions.paymentSettled();
    }
    return result;
  }
}
