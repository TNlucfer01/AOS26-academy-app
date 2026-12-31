// AOS26: a payment as the Academy app follows it (ticket #15, A-17; plan
// payments use the same screen later).

/// An answer that made a payment, with [checkout] or [url] when there is
/// something to pay.
abstract interface class HasPayLink {
  int get paymentId;

  /// A payment link's page, for a payment the owner made a link for.
  Uri? get url;

  /// What Razorpay's checkout opens with, passed on as the server sent it.
  Map<String, dynamic>? get checkout;
}

/// What the server opened for paying a payment.
class PayLink implements HasPayLink {
  const PayLink({required this.paymentId, required this.amountPaise, this.url, this.checkout});

  @override
  final int paymentId;
  @override
  final Uri? url;
  @override
  final Map<String, dynamic>? checkout;
  final int amountPaise;

  factory PayLink.fromJson(Map<String, dynamic> json) => PayLink(
        paymentId: (json['paymentId'] as num).toInt(),
        url: json['url'] == null ? null : Uri.parse(json['url'] as String),
        checkout: json['checkout'] as Map<String, dynamic>?,
        amountPaise: (json['amountPaise'] as num).toInt(),
      );
}

/// Lifecycle state of a payment as reported by the backend.
enum PaymentState {
  waiting('waiting'),
  paid('paid'),
  needsLook('needs_look'),
  failed('failed'),

  /// One that a newer server knows and this app doesn't: its words are shown,
  /// and nothing is offered for it.
  unknown('');

  const PaymentState(this.wire);
  final String wire;

  static PaymentState fromWire(String value) => switch (value) {
        'waiting' => PaymentState.waiting,
        'paid' => PaymentState.paid,
        'needs_look' => PaymentState.needsLook,
        'failed' => PaymentState.failed,
        _ => PaymentState.unknown,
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
    this.payLink,
  });

  final int id;
  final int amountPaise;

  /// How to pay it while it waits; null once it is settled, or from an older server.
  final PayLink? payLink;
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
        payLink: json['payLink'] == null ? null : PayLink.fromJson(json['payLink'] as Map<String, dynamic>),
      );
}
