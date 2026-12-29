// AOS26: A-17 Waiting for payment / Paid (ticket #15). After the Razorpay
// link, the app checks the payment every few seconds until the server's
// webhook has settled it. Plan payments use the same screen later.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/payments/payments_repository.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class PaymentViewModel extends ChangeNotifier {
  PaymentViewModel({
    required PaymentsRepository paymentsRepository,
    required this.paymentId,
    this.every = const Duration(seconds: 5),
  })  : _payments = paymentsRepository,
        downloadReceipt = Command1<void, int>(paymentsRepository.downloadReceipt) {
    check = ScreenLoader<AcademyPayment>(
      () => _payments.getPayment(paymentId),
      onValue: (payment) {
        if (payment.done) {
          _timer?.cancel();
          _timer = null;
        }
      },
    );
    reopen = Command0<void>(() async {
      final result = await _payments.reopen(paymentId);
      await check.execute(); // Razorpay's checkout has closed: it may be paid now
      return result;
    });
    _timer = Timer.periodic(every, (_) {
      if (!check.running) check.execute();
    });
  }

  final PaymentsRepository _payments;
  final int paymentId;

  /// How often to check while waiting.
  final Duration every;

  Timer? _timer;

  late final ScreenLoader<AcademyPayment> check;

  /// Open payment link again (A-17 · Payment cancelled / failed): the
  /// Razorpay page was closed or a card was declined, and the link still
  /// waits for payment.
  late final Command0<void> reopen;

  /// Download receipt once it is paid, by payment id (AD-32).
  final Command1<void, int> downloadReceipt;

  /// True while waiting, when this payment's link can be opened again.
  bool get canReopen => waiting && _payments.canReopen(paymentId);

  /// Why the link did not open again, or null.
  String? get reopenError => reopen.errorMessage;

  /// A competition's payment, so the screen offers Pay later and goes back
  /// to the competition; otherwise a plan payment.
  bool get forCompetition => payment?.competitionId != null;

  AcademyPayment? get payment => check.value;

  bool get waiting => payment == null || !payment!.done;

  String? get checkError => check.errorMessage;

  @override
  void dispose() {
    _timer?.cancel();
    check.dispose();
    reopen.dispose();
    downloadReceipt.dispose();
    super.dispose();
  }
}
