// AOS26: PaymentsRepository on the backend and the phone's browser.

import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/external_link_service.dart';
import 'payments_repository.dart';

class PaymentsRepositoryRemote extends PaymentsRepository {
  PaymentsRepositoryRemote({required ApiClient apiClient, required this._links}) : _api = apiClient;

  final ApiClient _api;
  final ExternalLinkService _links;

  /// Links opened since the app started, by payment id. Not saved: after a
  /// restart the Waiting screen keeps checking, without Open link again.
  final Map<int, Uri> _urls = {};

  @override
  Future<Result<void>> openLink(int paymentId, Uri url) {
    _urls[paymentId] = url;
    return _open(url);
  }

  @override
  bool canReopen(int paymentId) => _urls.containsKey(paymentId);

  @override
  Future<Result<void>> reopen(int paymentId) => _open(_urls[paymentId]);

  Future<Result<void>> _open(Uri? url) async {
    if (url != null && await _links.openOverApp(url)) return const Result.ok(null);
    return const Result.failure(
      ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
    );
  }

  @override
  Future<Result<AcademyPayment>> getPayment(int id) async {
    final result = await _api.getPayment(id);
    if (result case Ok(:final value) when value.done) {
      notifyListeners();
    }
    return result;
  }
}
