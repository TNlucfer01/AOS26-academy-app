// AOS26: Change package (ticket #24): new limits at once, the same end
// date, priced for the days left by the Quote. A package whose limit is
// below the academy's students shows the server's warning and can't be
// picked (D-23). With something to pay the payment link opens; with
// nothing to pay the change is applied at once.

import '../../../data/repositories/plan/plan_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../core/quote_purchase.dart';

class ChangePackageViewModel extends QuotePurchase<PackageChoices, PackageChoice, PackageChange> {
  ChangePackageViewModel({required PlanRepository planRepository})
      : _plan = planRepository,
        super(getQuote: planRepository.getPackageChoices);

  final PlanRepository _plan;

  /// Not the current package, nor one the students don't fit.
  @override
  List<PackageChoice> choicesOf(PackageChoices quote) => [
        for (final p in quote.packages)
          if (!p.current && p.studentsFit) p,
      ];

  @override
  int idOf(PackageChoice choice) => choice.id;

  @override
  Future<Result<PackageChange>> buy(PackageChoice choice) =>
      _plan.changePackageAndOpen(packageId: choice.id, expectedAmountPaise: choice.amountPaise);

  @override
  ApiException get nothingPicked => const ApiException.invalid(field: 'packageId', message: 'Choose a package.');
}
