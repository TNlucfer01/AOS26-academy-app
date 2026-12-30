// AOS26: Buy add-ons (ticket #24): extra students or credits at the add-on's
// price + 18% GST, shown before paying. Pay opens the payment link; the
// server adds the students or credits once it is paid.

import '../../../data/repositories/plan/plan_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/result.dart';
import '../../core/quote_purchase.dart';

class AddonsViewModel extends QuotePurchase<List<AddonChoice>, AddonChoice, PayLink> {
  AddonsViewModel({required PlanRepository planRepository})
      : _plan = planRepository,
        super(getQuote: planRepository.getAddons);

  final PlanRepository _plan;

  @override
  List<AddonChoice> choicesOf(List<AddonChoice> quote) => quote;

  @override
  int idOf(AddonChoice choice) => choice.id;

  @override
  Future<Result<PayLink>> buy(AddonChoice choice) =>
      _plan.buyAddonAndOpen(addonId: choice.id, expectedAmountPaise: choice.amountPaise);

  @override
  ApiException get nothingPicked => const ApiException.invalid(field: 'addonId', message: 'Choose one to buy.');
}
