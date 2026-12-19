// AOS26: PaymentsRepository on GET /api/academy/payments/:id.

import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import 'payments_repository.dart';

class PaymentsRepositoryRemote implements PaymentsRepository {
  PaymentsRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<AcademyPayment>> getPayment(int id) => _api.getPayment(id);
}
