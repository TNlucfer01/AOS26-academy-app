// AOS26: the academy's plan from the backend. The server reads only the
// signed-in academy's plan (#2). A plan payment is followed on the shared
// Waiting / Paid screen, which reads payments through CompetitionsRepository;
// when one finishes there, the plan reloads too.

import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/external_link_service.dart';
import '../competitions/competitions_repository.dart';
import '../notify_on_ok.dart';
import 'plan_repository.dart';

class PlanRepositoryRemote extends PlanRepository with NotifyOnOk {
  PlanRepositoryRemote({
    required ApiClient apiClient,
    required ExternalLinkService links,
    required CompetitionsRepository competitionsRepository,
  })  : _api = apiClient,
        _links = links,
        _payments = competitionsRepository {
    _payments.addListener(notifyListeners);
  }

  final ApiClient _api;
  final ExternalLinkService _links;
  final CompetitionsRepository _payments;

  @override
  Future<Result<PlanPage>> getPlan() => _api.getPlan();

  @override
  Future<Result<RenewQuote>> getRenewQuote() => _api.getRenewQuote();

  @override
  Future<Result<PayLink>> renewAndOpen({required int months, required int expectedAmountPaise}) =>
      notifyOnOk(_openLink(_api.renew(months: months, expectedAmountPaise: expectedAmountPaise)));

  /// Opens the payment link over the app once the server has made it.
  Future<Result<PayLink>> _openLink(Future<Result<PayLink>> call) async {
    final result = await call;
    if (result case Ok(:final value)) {
      final opened = await _links.openOverApp(value.url);
      if (!opened) {
        return const Result.failure(
          ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
        );
      }
    }
    return result;
  }

  @override
  void dispose() {
    _payments.removeListener(notifyListeners);
    super.dispose();
  }
}
