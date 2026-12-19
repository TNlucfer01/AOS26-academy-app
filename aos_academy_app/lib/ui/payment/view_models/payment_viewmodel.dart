// AOS26: A-17 Waiting for payment / Paid (ticket #15). After the Razorpay
// link, the app checks the payment every few seconds until the server's
// webhook has settled it. Plan payments use the same screen later.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class PaymentViewModel extends ChangeNotifier {
  PaymentViewModel({
    required CompetitionsRepository competitionsRepository,
    required this.paymentId,
    this.every = const Duration(seconds: 5),
  }) : _competitions = competitionsRepository {
    check = ScreenLoader<AcademyPayment>(
      () => _competitions.getPayment(paymentId),
      onValue: (payment) {
        if (payment.done) {
          _timer?.cancel();
          _timer = null;
        }
      },
    );
    _timer = Timer.periodic(every, (_) {
      if (!check.running) check.execute();
    });
  }

  final CompetitionsRepository _competitions;
  final int paymentId;

  /// How often to check while waiting.
  final Duration every;

  Timer? _timer;

  late final ScreenLoader<AcademyPayment> check;

  AcademyPayment? get payment => check.value;

  bool get waiting => payment == null || !payment!.done;

  String? get checkError => check.errorMessage;

  @override
  void dispose() {
    _timer?.cancel();
    check.dispose();
    super.dispose();
  }
}
