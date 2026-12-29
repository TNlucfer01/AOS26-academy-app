// AOS26: downloading receipts (AD-32), for the view models of Plan and payments
// and of the Paid screen. It knows which payment it is about, so what happened to
// one receipt never shows on another payment.

import '../../data/repositories/payments/payments_repository.dart';
import '../../domain/models/saved_file.dart';
import '../../utils/command.dart';
import '../../utils/result.dart';
import 'command_api_error.dart';

class ReceiptDownload {
  ReceiptDownload(PaymentsRepository payments) {
    save = Command1<SavedFile?, int>((paymentId) {
      _paymentId = paymentId;
      open.clearResult();
      return payments.downloadReceipt(paymentId);
    });
    open = Command1<void, SavedFile>(payments.openReceipt);
  }

  /// Saves the receipt of a payment, by its id. Null when the academy went back
  /// without choosing a place.
  late final Command1<SavedFile?, int> save;

  /// Shows a saved receipt.
  late final Command1<void, SavedFile> open;

  int? _paymentId;

  /// This payment's saved receipt, or null.
  SavedFile? savedFor(int paymentId) => switch (save.result) {
        Ok(:final value) when _paymentId == paymentId => value,
        _ => null,
      };

  /// What went wrong with this payment's receipt, or null.
  String? errorFor(int paymentId) => _paymentId == paymentId ? save.errorMessage ?? open.errorMessage : null;

  /// Forgets what went wrong, for a payment that is opened again. A saved
  /// receipt can still be opened.
  void clearError() {
    if (save.failed) save.clearResult();
    if (open.failed) open.clearResult();
  }

  void dispose() {
    save.dispose();
    open.dispose();
  }
}
