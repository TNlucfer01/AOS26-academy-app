// AOS26: A-15 Plan and payments (ticket #22): the package, end date,
// students used and limit, credits left with their history, and the
// payments. Renew (#23), Change package and add-ons (#24) start here.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/payments/payments_repository.dart';
import '../../../data/repositories/plan/plan_repository.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class PlanViewModel extends ChangeNotifier {
  PlanViewModel({required PlanRepository planRepository, required PaymentsRepository paymentsRepository})
      : _plan = planRepository,
        downloadReceipt = Command1<void, int>(paymentsRepository.downloadReceipt) {
    load = ScreenLoader<PlanPage>(_plan.getPlan, reloadOn: _plan);
  }

  final PlanRepository _plan;

  late final ScreenLoader<PlanPage> load;

  /// Download receipt on a paid payment, by payment id (AD-32).
  final Command1<void, int> downloadReceipt;

  String _paymentQuery = '';
  String get paymentQuery => _paymentQuery;

  void searchPayments(String text) {
    if (text == _paymentQuery) return;
    _paymentQuery = text;
    notifyListeners();
  }

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  PlanSummary? get plan => load.value?.plan;
  List<CreditChange> get creditHistory => load.value?.creditHistory ?? const [];
  List<PlanPayment> get allPayments => load.value?.payments ?? const [];
  List<PlanPayment> get payments {
    final all = allPayments;
    final needle = _paymentQuery.trim().toLowerCase();
    if (needle.isEmpty) return all;
    return [
      for (final p in all)
        if (p.description.toLowerCase().contains(needle)) p,
    ];
  }

  @override
  void dispose() {
    load.dispose();
    downloadReceipt.dispose();
    super.dispose();
  }
}
