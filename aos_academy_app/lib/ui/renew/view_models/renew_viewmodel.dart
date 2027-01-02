// AOS26: Renew the plan (ticket #23): 1, 3, 6 or 12 months at price x months
// + 18% GST, from the Quote (D-76). Days left carry over; credits left end,
// so an early renewal warns first. Pay opens the payment link and the
// Waiting / Paid screen follows it. Works with an ended plan too.

import '../../../data/repositories/plan/plan_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../core/quote_purchase.dart';

class RenewViewModel extends QuotePurchase<RenewQuote, RenewOption, PayLink> {
  RenewViewModel({required PlanRepository planRepository})
      : _plan = planRepository,
        super(getQuote: planRepository.getRenewQuote);

  final PlanRepository _plan;

  @override
  List<RenewOption> choicesOf(RenewQuote quote) => quote.options;

  @override
  int idOf(RenewOption choice) => choice.months;

  /// As long as last time (AD-40), or the first length.
  @override
  RenewOption? firstPick(RenewQuote quote) =>
      quote.options.where((o) => o.months == quote.lastMonths).firstOrNull ?? quote.options.firstOrNull;

  @override
  Future<Result<PayLink>> buy(RenewOption choice) =>
      _plan.renewAndOpen(months: choice.months, expectedAmountPaise: choice.amountPaise);

  @override
  ApiException get nothingPicked => const ApiException.invalid(field: 'months', message: 'Choose how long to renew for.');
}
