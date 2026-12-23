// AOS26: a payment as the Academy app follows it (ticket #15, A-17; plan
// payments use the same screen later).

/// An answer that made a payment, with its link when there is something to pay.
abstract interface class HasPayLink {
  int get paymentId;
  Uri? get url;
}

/// The Razorpay link the server opened for a payment.
class PayLink implements HasPayLink {
  const PayLink({required this.paymentId, required this.url, required this.amountPaise});

  @override
  final int paymentId;
  @override
  final Uri url;
  final int amountPaise;

  factory PayLink.fromJson(Map<String, dynamic> json) => PayLink(
        paymentId: (json['paymentId'] as num).toInt(),
        url: Uri.parse(json['url'] as String),
        amountPaise: (json['amountPaise'] as num).toInt(),
      );
}

/// Lifecycle state of a payment as reported by the backend.
enum PaymentState {
  waiting('waiting'),
  paid('paid'),
  needsLook('needs_look'),
  failed('failed');

  const PaymentState(this.wire);
  final String wire;

  static PaymentState fromWire(String value) => switch (value) {
        'waiting' => PaymentState.waiting,
        'paid' => PaymentState.paid,
        'needs_look' => PaymentState.needsLook,
        'failed' => PaymentState.failed,
        _ => throw FormatException('Unknown payment state: $value'),
      };
}

class AcademyPayment {
  const AcademyPayment({
    required this.id,
    required this.amountPaise,
    required this.state,
    required this.stateWords,
    required this.done,
    this.competitionId,
  });

  final int id;
  final int amountPaise;
  final int? competitionId;

  /// waiting | paid | needs_look | failed
  final PaymentState state;

  /// The server's words: "Waiting for payment", "Paid", ...
  final String stateWords;

  /// Settled one way or another: stop checking.
  final bool done;

  bool get paid => state == PaymentState.paid || state == PaymentState.needsLook;

  factory AcademyPayment.fromJson(Map<String, dynamic> json) => AcademyPayment(
        id: (json['id'] as num).toInt(),
        amountPaise: (json['amountPaise'] as num).toInt(),
        competitionId: (json['competitionId'] as num?)?.toInt(),
        state: PaymentState.fromWire(json['state'] as String),
        stateWords: json['stateWords'] as String,
        done: json['done'] as bool,
      );
}
