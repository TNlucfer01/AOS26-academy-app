// AOS26: Plan and payments JSON routes for FakeApiClient (#22 onward). Each
// academy reads only its own plan, credit history and payments.

part of 'fake_api_client.dart';

/// A credit change, as the fake server keeps it.
class FakeCreditChange {
  FakeCreditChange({
    required this.id,
    required this.academyId,
    required this.change,
    required this.reasonText,
    required this.balanceAfter,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.utc(2026, 12, 1, 5);

  final int id;
  final int academyId;
  final int change;
  final String reasonText;
  final int balanceAfter;
  final DateTime createdAt;
}

/// A payment in the Plan and payments list, as the fake server keeps it.
class FakePlanPayment {
  FakePlanPayment({
    required this.id,
    required this.academyId,
    required this.description,
    required this.amountPaise,
    this.status = 'paid',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.utc(2026, 12, 1, 5);

  final int id;
  final int academyId;
  final String description;
  final int amountPaise;
  String status;
  final DateTime createdAt;

  String get statusWords => switch (status) {
        'paid' => 'Paid',
        'pending' => 'Waiting for payment',
        _ => 'Not paid',
      };
}

mixin _FakePlan on _FakeApiBase, _FakeCompetitions {
  /// Renewals waiting for payment (#23), by payment id.
  final Map<int, ({int academyId, int months})> renewals = {};

  /// Every Renew sent, in order.
  final List<({int months, int expectedAmountPaise})> renewCalls = [];

  /// The Quote: price x months + 18% GST, as on the server.
  static int _withGst(int base) => base + (base * 18 / 100).round();

  /// What Razorpay's webhook does for a renewal: the payment is paid, the
  /// days left carry over, and the new plan's credits replace the old ones.
  void settleRenewal(int paymentId) {
    settlePayment(paymentId);
    final r = renewals.remove(paymentId)!;
    final a = academies.firstWhere((x) => x.id == r.academyId);
    final now = DateTime.utc(2027, 1, 10);
    final from = a.standing == 'expired' || a.planEndsAt.isBefore(now) ? now : a.planEndsAt;
    a
      ..standing = 'active'
      ..planEndsAt = from.add(Duration(days: 30 * r.months))
      ..creditsTotal = a.creditsPerMonth * r.months
      ..creditsLeft = a.creditsPerMonth * r.months
      ..creditsHeld = 0;
    for (final p in planPayments.where((p) => p.id == paymentId)) {
      p.status = 'paid';
    }
  }

  /// Every academy's credit changes, newest first.
  final List<FakeCreditChange> creditChanges = [
    FakeCreditChange(id: 2, academyId: 1, change: -35, reasonText: 'Assessment: Weekly 12', balanceAfter: 165),
    FakeCreditChange(id: 1, academyId: 1, change: 200, reasonText: 'Plan started', balanceAfter: 200),
    FakeCreditChange(id: 3, academyId: 2, change: 100, reasonText: 'Plan started', balanceAfter: 100),
  ];

  /// Every academy's payments, newest first.
  final List<FakePlanPayment> planPayments = [
    FakePlanPayment(id: 41, academyId: 1, description: 'Renew · Standard', amountPaise: 118000),
    FakePlanPayment(id: 43, academyId: 2, description: 'New · Starter', amountPaise: 59000),
  ];

  /// How many times Plan and payments was read.
  int planReads = 0;

  http.Response? _routePlan(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/plan') {
      planReads++;
      final expired = a.standing == 'expired';
      return _jsonOk({
        'plan': {
          'packageId': a.packageId,
          'packageName': a.packageName,
          'standing': a.standing,
          'planEndsAt': a.planEndsAt.toUtc().toIso8601String(),
          'daysLeft': expired ? 0 : 30,
          'studentsUsed': a.studentsUsed,
          'studentLimit': a.studentLimit,
          'creditsTotal': a.creditsTotal,
          'creditsUsed': a.creditsTotal - a.creditsLeft - a.creditsHeld,
          'creditsHeld': a.creditsHeld,
          'creditsLeft': a.creditsLeft,
          'planWarning': expired ? null : a.planWarning,
          'expiredMessage': expired
              ? 'Your plan ended on 31 Jan 2027. Renew to add students and send assessments again.'
              : null,
        },
        'creditHistory': [
          for (final h in creditChanges)
            if (h.academyId == a.id)
              {
                'id': h.id,
                'change': h.change,
                'reasonText': h.reasonText,
                'balanceAfter': h.balanceAfter,
                'createdAt': h.createdAt.toIso8601String(),
              },
        ],
        'payments': [
          for (final p in planPayments)
            if (p.academyId == a.id)
              {
                'id': p.id,
                'purpose': 'renew',
                'description': p.description,
                'amountPaise': p.amountPaise,
                'status': p.status,
                'statusWords': p.statusWords,
                'createdAt': p.createdAt.toIso8601String(),
                'paidAt': p.status == 'paid' ? p.createdAt.toIso8601String() : null,
              },
        ],
      });
    }
    if (method == 'GET' && path == '/plan/renew') {
      final left = a.creditsLeft;
      return _jsonOk({
        'packageId': a.packageId,
        'packageName': a.packageName,
        'options': [
          for (final months in const [1, 3, 6, 12])
            {
              'months': months,
              'baseAmountPaise': a.pricePerMonthPaise * months,
              'gstPaise': _withGst(a.pricePerMonthPaise * months) - a.pricePerMonthPaise * months,
              'amountPaise': _withGst(a.pricePerMonthPaise * months),
              'credits': a.creditsPerMonth * months,
              'studentLimit': a.studentLimit,
            },
        ],
        'daysLeft': a.standing == 'expired' ? 0 : 30,
        'creditsLeft': left,
        'creditsWarning': a.standing != 'expired' && left > 0
            ? 'Your $left ${left == 1 ? 'credit' : 'credits'} left will end when the new plan starts.'
            : null,
      });
    }

    if (method == 'POST' && path == '/plan/renew') {
      final months = (body['months'] as num?)?.toInt() ?? 0;
      final expected = (body['expectedAmountPaise'] as num?)?.toInt() ?? -1;
      renewCalls.add((months: months, expectedAmountPaise: expected));
      if (!const [1, 3, 6, 12].contains(months)) {
        return _jsonError(400, ApiErrorCodes.invalid, 'Choose 1, 3, 6 or 12 months.', field: 'months');
      }
      final amount = _withGst(a.pricePerMonthPaise * months);
      if (expected != amount) {
        return _jsonError(409, ApiErrorCodes.priceChanged, 'The price changed, check it again.', field: 'expectedAmountPaise');
      }
      if (!razorpayReady) return _jsonError(503, ApiErrorCodes.razorpayNotSetUp, 'Online payment is not set up.');
      if (renewals.values.any((r) => r.academyId == a.id)) {
        return _jsonError(
          409,
          ApiErrorCodes.pendingExists,
          'You already have a renewal or package change waiting for payment. Pay that one, or ask Markitech to cancel it.',
        );
      }
      final id = 600 + payments.length;
      payments[id] = (
        academyId: a.id,
        competitionId: null,
        registrationIds: const [],
        amountPaise: amount,
        state: PaymentState.waiting,
      );
      renewals[id] = (academyId: a.id, months: months);
      planPayments.insert(
        0,
        FakePlanPayment(
          id: id,
          academyId: a.id,
          description: 'Renew · ${a.packageName}',
          amountPaise: amount,
          status: 'pending',
          createdAt: DateTime.utc(2027, 1, 10, 5),
        ),
      );
      return _jsonOk(WireFixtures.payLink(id, 'https://rzp.io/i/fake$id', amount), 201);
    }
    return null;
  }
}
