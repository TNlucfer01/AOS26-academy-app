// AOS26: the academy's plan from the backend. The server reads only the
// signed-in academy's plan (#2). A plan payment is followed on the shared
// Waiting / Paid screen, which reads payments through CompetitionsRepository;
// when one finishes there, the plan reloads too. The plan's students used and
// credits change with students and assessments, so it reloads when those
// change as well (#115).

import 'package:flutter/foundation.dart';

import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/external_link_service.dart';
import '../assessments/assessments_repository.dart';
import '../competitions/competitions_repository.dart';
import '../notify_on_ok.dart';
import '../students/students_repository.dart';
import 'plan_repository.dart';

class PlanRepositoryRemote extends PlanRepository with NotifyOnOk {
  PlanRepositoryRemote({
    required ApiClient apiClient,
    required this._links,
    required CompetitionsRepository competitionsRepository,
    StudentsRepository? studentsRepository,
    AssessmentsRepository? assessmentsRepository,
  })  : _api = apiClient,
        _payments = competitionsRepository,
        _peers = [?studentsRepository, ?assessmentsRepository] {
    _payments.addListener(notifyListeners);
    for (final peer in _peers) {
      peer.addListener(notifyListeners);
    }
  }

  /// Students and assessments: adding, approving, archiving or deleting a
  /// student changes students used, and sending a test changes credits.
  final List<ChangeNotifier> _peers;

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

  @override
  Future<Result<PackageChoices>> getPackageChoices() => _api.getPackageChoices();

  @override
  Future<Result<PackageChange>> changePackageAndOpen({required int packageId, required int expectedAmountPaise}) =>
      notifyOnOk(_openChange(_api.changePackage(packageId: packageId, expectedAmountPaise: expectedAmountPaise)));

  @override
  Future<Result<List<AddonChoice>>> getAddons() => _api.getAddons();

  @override
  Future<Result<PayLink>> buyAddonAndOpen({required int addonId, required int expectedAmountPaise}) =>
      notifyOnOk(_openLink(_api.buyAddon(addonId: addonId, expectedAmountPaise: expectedAmountPaise)));

  static Result<T> _notOpened<T>() => Result.failure(
        const ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
      );

  /// A package change with something to pay opens its link; one applied at once has none.
  Future<Result<PackageChange>> _openChange(Future<Result<PackageChange>> call) async {
    final result = await call;
    if (result case Ok(:final value)) {
      final url = value.url;
      if (url != null) _payments.rememberPaymentLink(value.paymentId, url);
      if (url != null && !await _links.openOverApp(url)) return _notOpened<PackageChange>();
    }
    return result;
  }

  /// Opens the payment link over the app once the server has made it.
  Future<Result<PayLink>> _openLink(Future<Result<PayLink>> call) async {
    final result = await call;
    if (result case Ok(:final value)) {
      _payments.rememberPaymentLink(value.paymentId, value.url);
      if (!await _links.openOverApp(value.url)) return _notOpened<PayLink>();
    }
    return result;
  }

  @override
  void dispose() {
    _payments.removeListener(notifyListeners);
    for (final peer in _peers) {
      peer.removeListener(notifyListeners);
    }
    super.dispose();
  }
}
