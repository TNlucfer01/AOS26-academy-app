// AOS26: Buy add-ons (ticket #24): extra students or credits at the add-on's
// price + 18% GST, shown before paying. Pay opens the payment link; the
// server adds the students or credits once it is paid.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/plan/plan_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class AddonsViewModel extends ChangeNotifier {
  AddonsViewModel({required PlanRepository planRepository}) : _plan = planRepository {
    load = ScreenLoader<List<AddonChoice>>(_plan.getAddons);
    buy = Command0<PayLink>(_buy);
  }

  final PlanRepository _plan;

  late final ScreenLoader<List<AddonChoice>> load;

  /// Opens the picked add-on's payment link.
  late final Command0<PayLink> buy;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  List<AddonChoice> get addons => load.value ?? const [];

  int? _pickedId;

  AddonChoice? get picked {
    for (final a in addons) {
      if (a.id == _pickedId) return a;
    }
    return null;
  }

  void pick(AddonChoice addon) {
    _pickedId = addon.id;
    notifyListeners();
  }

  String? get buyError => buy.errorMessage;

  Refusal? get refusal => buy.refusal;

  Future<Result<PayLink>> _buy() async {
    final addon = picked;
    if (addon == null) {
      return const Result.failure(ApiException.invalid(field: 'addonId', message: 'Choose an add-on.'));
    }
    final result = await _plan.buyAddonAndOpen(addonId: addon.id, expectedAmountPaise: addon.amountPaise);
    if (result case Failure(:final error) when error is ApiException && error.code == ApiErrorCodes.priceChanged) {
      await load.execute();
    }
    return result;
  }

  @override
  void dispose() {
    buy.dispose();
    load.dispose();
    super.dispose();
  }
}
