// AOS26: the whole life of a Razorpay pay link, for plan and competition
// payments alike (or Razorpay's checkout in its place): open it over the app, keep it so it can be opened again,
// and read the payment until the server settles it (#15). Then its receipt (AD-32).

import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/external_link_service.dart';
import '../academy_changes.dart';

class PaymentsRepository {
  PaymentsRepository({required ApiClient apiClient, required this._links, required this._changes}) : _api = apiClient;

  final ApiClient _api;
  final ExternalLinkService _links;
  final AcademyChanges _changes;

  /// What was opened since the app started, by payment id. Not saved: after a
  /// restart the Waiting screen keeps checking, without Open link again.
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

  /// True when this payment's link was opened since the app started.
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

  /// Opens a paid payment's receipt in the browser, which downloads it (AD-32).
  /// A new address each time: the last one may have ended.
  Future<Result<void>> downloadReceipt(int id) async {
    switch (await _api.getReceiptUrl(id)) {
      case Failure(:final error):
        return Result.failure(error);
      case Ok(:final value):
        if (await _links.open(value)) return const Result.ok(null);
        return const Result.failure(
          ApiException(
            status: 0,
            code: 'RECEIPT_NOT_OPENED',
            message: "The receipt didn't open. Check your browser and try again.",
          ),
        );
    }
  }

  /// Reads one payment. Once it has finished, the plan or the entries it paid
  /// for have changed, and families hear about paid entries.
  Future<Result<AcademyPayment>> getPayment(int id) async {
    final result = await _api.getPayment(id);
    if (result case Ok(:final value) when value.done) {
      _changes.tell(const {Fact.plan, Fact.entries, Fact.messages});
    }
    return result;
  }
}
