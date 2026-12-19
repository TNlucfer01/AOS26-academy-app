// AOS26: A-17 Waiting for payment / Paid (ticket #15). After the Razorpay
// link, the app checks the payment every few seconds until the server's
// webhook has settled it. Plan payments use the same screen later.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../data/repositories/payments/payments_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class PaymentViewModel extends ChangeNotifier {
  PaymentViewModel({
    required PaymentsRepository paymentsRepository,
    required CompetitionsRepository competitionsRepository,
    required this.paymentId,
    this.every = const Duration(seconds: 5),
  })  : _payments = paymentsRepository,
        _competitions = competitionsRepository {
    check = Command0<void>(_check)..execute();
    _timer = Timer.periodic(every, (_) {
      if (!check.running) check.execute();
    });
  }

  final PaymentsRepository _payments;
  final CompetitionsRepository _competitions;
  final int paymentId;

  /// How often to check while waiting.
  final Duration every;

  Timer? _timer;

  late final Command0<void> check;

  AcademyPayment? _payment;
  AcademyPayment? get payment => _payment;

  bool get waiting => _payment == null || !_payment!.done;

  String? get checkError => switch (check.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  Future<Result<void>> _check() async {
    final result = await _payments.getPayment(paymentId);
    if (result case Ok(:final value)) {
      _payment = value;
      if (value.done) {
        _timer?.cancel();
        _timer = null;
        // The competition and its entries now show Paid.
        if (value.competitionId != null) _competitions.paymentSettled();
      }
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
