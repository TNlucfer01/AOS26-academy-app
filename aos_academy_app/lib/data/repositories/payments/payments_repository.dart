// AOS26: the whole life of a Razorpay pay link, for plan and competition
// payments alike (or Razorpay's checkout in its place): open it over the app, keep it so it can be opened again,
// and read the payment until the server settles it (#15). Then its receipt (AD-32).

import 'package:flutter/foundation.dart';

import '../../../domain/models/payment.dart';
import '../../../domain/models/saved_file.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/external_link_service.dart';
import '../../services/file_save_service.dart';
import '../academy_changes.dart';

class PaymentsRepository {
  PaymentsRepository({
    required ApiClient apiClient,
    required this._links,
    required this._files,
    required this._changes,
  }) : _api = apiClient;

  final ApiClient _api;
  final ExternalLinkService _links;
  final FileSaveService _files;
  final AcademyChanges _changes;

  /// How to pay each payment that waits, by payment id: from the answer to Pay,
  /// and from the payment itself, so it works after a restart too.
  final Map<int, HasPayLink> _opened = {};

  /// Once the server has answered [call], keeps its pay link while the app
  /// runs and opens it over the app; a checkout is waited for. An answer with nothing to pay has none.
  Future<Result<T>> openLinkOf<T extends HasPayLink>(Future<Result<T>> call) async {
    final result = await call;
    if (result case Ok(:final value)) {
      // Even if the link won't open below, the payment is now on the plan.
      _changes.tell(const {Fact.plan});
      if (value.url != null || value.checkout != null) {
        _opened[value.paymentId] = value;
        final opened = await _open(value);
        if (opened case Failure(:final error)) return Result.failure(error);
      }
    }
    return result;
  }

  /// True when we know how to pay this payment.
  bool canReopen(int paymentId) => _opened.containsKey(paymentId);

  /// Opens this payment's link again (A-17 · Payment cancelled).
  Future<Result<void>> reopen(int paymentId) => _open(_opened[paymentId]);

  Future<Result<void>> _open(HasPayLink? link) async {
    final opened = switch (link) {
      HasPayLink(:final checkout?) => await _links.openCheckout(checkout),
      HasPayLink(:final url?) => await _links.openOverApp(url),
      _ => false,
    };
    if (opened) return const Result.ok(null);
    return const Result.failure(
      ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
    );
  }

  /// Saves a paid payment's receipt on this phone, without leaving the app
  /// (AD-32). A new address each time: the last one may have ended. Null when
  /// the academy went back without choosing a place.
  Future<Result<SavedFile?>> downloadReceipt(int id) async {
    final Uri url;
    switch (await _api.getReceiptUrl(id)) {
      case Failure(:final error):
        return Result.failure(error);
      case Ok(:final value):
        url = value;
    }
    switch (await _api.fetchBytes('$url')) {
      case Failure(:final error):
        return Result.failure(error);
      case Ok(value: null):
        return _receiptFailure('RECEIPT_NOT_DOWNLOADED', "The receipt didn't download. Please try again.");
      case Ok(:final value?):
        try {
          return Result.ok(await _files.savePdf(url.pathSegments.last, value));
        } on Exception catch (e) {
          debugPrint('A receipt was not saved: $e');
          return _receiptFailure(
            'RECEIPT_NOT_SAVED',
            "The receipt couldn't be saved. Check that this phone has free space and try again.",
          );
        }
    }
  }

  /// Shows a saved receipt in the phone's PDF app.
  Future<Result<void>> openReceipt(SavedFile file) async {
    if (await _files.openPdf(file.uri)) return const Result.ok(null);
    return _receiptFailure('RECEIPT_NOT_OPENED', 'No app on this phone could open the PDF. The receipt is still saved.');
  }

  Result<T> _receiptFailure<T>(String code, String message) =>
      Result.failure(ApiException(status: 0, code: code, message: message));

  /// Reads one payment. Once it has finished, the plan or the entries it paid
  /// for have changed, and families hear about paid entries.
  Future<Result<AcademyPayment>> getPayment(int id) async {
    final result = await _api.getPayment(id);
    if (result case Ok(value: AcademyPayment(:final payLink?))) _opened[id] = payLink;
    if (result case Ok(:final value) when value.done) {
      _changes.tell(const {Fact.plan, Fact.entries, Fact.messages});
    }
    return result;
  }
}
