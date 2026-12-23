// AOS26: the academy's plan, credits and payments (A-15, tickets #22 to #24).
//
// The server reads only the signed-in academy's plan (#2). A plan payment is
// followed on the shared Waiting / Paid screen, which reads payments through
// PaymentsRepository; when one finishes there, the plan reloads too. The plan's
// students used and credits change with students and assessments, so it
// reloads when those change as well (#115).

import 'package:flutter/foundation.dart';

import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../assessments/assessments_repository.dart';
import '../notify_on_ok.dart';
import '../payments/payments_repository.dart';
import '../students/students_repository.dart';

class PlanRepository extends ChangeNotifier with NotifyOnOk {
  PlanRepository({
    required ApiClient apiClient,
    required PaymentsRepository paymentsRepository,
    StudentsRepository? studentsRepository,
    AssessmentsRepository? assessmentsRepository,
  })  : _api = apiClient,
        _payments = paymentsRepository,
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
  final PaymentsRepository _payments;

  /// Plan and payments (#22).
  Future<Result<PlanPage>> getPlan() => _api.getPlan();

  /// The Quote for each renewal length (#23).
  Future<Result<RenewQuote>> getRenewQuote() => _api.getRenewQuote();

  /// Opens the renewal and its payment link over the app (#23). The Waiting
  /// / Paid screen follows the payment.
  Future<Result<PayLink>> renewAndOpen({required int months, required int expectedAmountPaise}) =>
      notifyOnOk(_openLink(_api.renew(months: months, expectedAmountPaise: expectedAmountPaise)));

  /// Packages with the Quote to change now (#24).
  Future<Result<PackageChoices>> getPackageChoices() => _api.getPackageChoices();

  /// Changes package now (#24). With something to pay, the payment link
  /// opens over the app; with nothing to pay, it is applied at once.
  Future<Result<PackageChange>> changePackageAndOpen({required int packageId, required int expectedAmountPaise}) =>
      notifyOnOk(_openChange(_api.changePackage(packageId: packageId, expectedAmountPaise: expectedAmountPaise)));

  /// Add-ons on offer (#24).
  Future<Result<List<AddonChoice>>> getAddons() => _api.getAddons();

  /// Buys an add-on (#24): its payment link opens over the app.
  Future<Result<PayLink>> buyAddonAndOpen({required int addonId, required int expectedAmountPaise}) =>
      notifyOnOk(_openLink(_api.buyAddon(addonId: addonId, expectedAmountPaise: expectedAmountPaise)));

  /// A package change with something to pay opens its link; one applied at once has none.
  Future<Result<PackageChange>> _openChange(Future<Result<PackageChange>> call) async {
    final result = await call;
    if (result case Ok(:final value)) {
      final url = value.url;
      if (url != null) {
        final opened = await _payments.openLink(value.paymentId, url);
        if (opened case Failure(:final error)) return Result.failure(error);
      }
    }
    return result;
  }

  /// Opens the payment link over the app once the server has made it.
  Future<Result<PayLink>> _openLink(Future<Result<PayLink>> call) async {
    final result = await call;
    if (result case Ok(:final value)) {
      final opened = await _payments.openLink(value.paymentId, value.url);
      if (opened case Failure(:final error)) return Result.failure(error);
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
