// AOS26: Renew the plan (ticket #23): 1, 3, 6 or 12 months at price x months
// + 18% GST, from the Quote (D-76). Days left carry over; credits left end,
// so an early renewal warns first. Pay opens the payment link and the
// Waiting / Paid screen follows it. Works with an ended plan too.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/plan/plan_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/payment.dart';
import '../../../domain/models/plan.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class RenewViewModel extends ChangeNotifier {
  RenewViewModel({required PlanRepository planRepository}) : _plan = planRepository {
    load = ScreenLoader<RenewQuote>(
      _plan.getRenewQuote,
      onValue: (quote) {
        // Keep the length picked when the Quote is read again.
        final months = _months;
        if (months == null || !quote.options.any((o) => o.months == months)) {
          _months = quote.options.isEmpty ? null : quote.options.first.months;
        }
      },
    );
    pay = Command0<PayLink>(_pay);
  }

  final PlanRepository _plan;

  late final ScreenLoader<RenewQuote> load;

  /// Opens the renewal and its payment link.
  late final Command0<PayLink> pay;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  RenewQuote? get quote => load.value;

  int? _months;
  int? get months => _months;

  RenewOption? get chosen {
    for (final o in quote?.options ?? const <RenewOption>[]) {
      if (o.months == _months) return o;
    }
    return null;
  }

  void choose(int months) {
    _months = months;
    notifyListeners();
  }

  /// The server's words when Pay was refused, or null.
  String? get payError => pay.errorMessage;

  Future<Result<PayLink>> _pay() async {
    final option = chosen;
    if (option == null) {
      return const Result.failure(ApiException.invalid(field: 'months', message: 'Choose how long to renew for.'));
    }
    final result = await _plan.renewAndOpen(months: option.months, expectedAmountPaise: option.amountPaise);
    // A changed price: read the Quote again so the new total shows.
    if (result case Failure(:final error) when error is ApiException && error.code == ApiErrorCodes.priceChanged) {
      await load.execute();
    }
    return result;
  }

  @override
  void dispose() {
    pay.dispose();
    load.dispose();
    super.dispose();
  }
}
