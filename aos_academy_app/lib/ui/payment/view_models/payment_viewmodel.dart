// AOS26: A-17 Waiting for payment / Paid (ticket #15). After the Razorpay
// link, the app checks the payment every few seconds until the server's
// webhook has settled it. Plan payments use the same screen later.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/command.dart';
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
    reopen = Command0<void>(() => _competitions.reopenPaymentLink(paymentId));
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

  /// Open payment link again (A-17 · Payment cancelled / failed): the
  /// Razorpay page was closed or a card was declined, and the link still
  /// waits for payment.
  late final Command0<void> reopen;

  /// True while waiting, when this payment's link can be opened again.
  bool get canReopen => waiting && _competitions.canReopenPaymentLink(paymentId);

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
    super.dispose();
  }
}
