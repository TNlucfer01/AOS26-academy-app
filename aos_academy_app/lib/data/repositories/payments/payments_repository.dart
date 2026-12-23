// AOS26: the whole life of a Razorpay pay link, for plan and competition
// payments alike: open it over the app, keep it so it can be opened again,
// and read the payment until the server settles it (#15). Listens-to-me
// repositories reload when a payment finishes.

import 'package:flutter/foundation.dart';

import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';

abstract class PaymentsRepository extends ChangeNotifier {
  /// Keeps the link while the app runs, then opens it over the app.
  Future<Result<void>> openLink(int paymentId, Uri url);

  /// True when this payment's link was opened since the app started.
  bool canReopen(int paymentId);

  /// Opens this payment's link again (A-17 · Payment cancelled).
  Future<Result<void>> reopen(int paymentId);

  /// Reads one payment; listeners are told when it has finished.
  Future<Result<AcademyPayment>> getPayment(int id);
}
