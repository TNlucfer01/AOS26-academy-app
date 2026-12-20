// AOS26: the academy's plan, credits and payments (A-15, tickets #22 to
// #24). Plan and payments listens and reloads when a plan payment is
// opened or finishes.

import 'package:flutter/foundation.dart';

import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';

abstract class PlanRepository extends ChangeNotifier {
  /// Plan and payments (#22).
  Future<Result<PlanPage>> getPlan();

  /// The Quote for each renewal length (#23).
  Future<Result<RenewQuote>> getRenewQuote();

  /// Opens the renewal and its payment link over the app (#23). The Waiting
  /// / Paid screen follows the payment.
  Future<Result<PayLink>> renewAndOpen({required int months, required int expectedAmountPaise});

  /// Packages with the Quote to change now (#24).
  Future<Result<PackageChoices>> getPackageChoices();

  /// Changes package now (#24). With something to pay, the payment link
  /// opens over the app; with nothing to pay, it is applied at once.
  Future<Result<PackageChange>> changePackageAndOpen({required int packageId, required int expectedAmountPaise});

  /// Add-ons on offer (#24).
  Future<Result<List<AddonChoice>>> getAddons();

  /// Buys an add-on (#24): its payment link opens over the app.
  Future<Result<PayLink>> buyAddonAndOpen({required int addonId, required int expectedAmountPaise});
}
