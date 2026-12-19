// AOS26: a payment as the Academy app follows it (ticket #15, A-17; plan
// payments use the same screen later).

/// The Razorpay link the server opened for a payment.
class PayLink {
  const PayLink({required this.paymentId, required this.url, required this.amountPaise});

  final int paymentId;
  final Uri url;
  final int amountPaise;

  factory PayLink.fromJson(Map<String, dynamic> json) => PayLink(
        paymentId: (json['paymentId'] as num).toInt(),
        url: Uri.parse(json['url'] as String),
        amountPaise: (json['amountPaise'] as num).toInt(),
      );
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
  final String state;

  /// The server's words: "Waiting for payment", "Paid", ...
  final String stateWords;

  /// Settled one way or another: stop checking.
  final bool done;

  bool get paid => state == 'paid' || state == 'needs_look';

  factory AcademyPayment.fromJson(Map<String, dynamic> json) => AcademyPayment(
        id: (json['id'] as num).toInt(),
        amountPaise: (json['amountPaise'] as num).toInt(),
        competitionId: (json['competitionId'] as num?)?.toInt(),
        state: json['state'] as String,
        stateWords: json['stateWords'] as String,
        done: json['done'] as bool,
      );
}
