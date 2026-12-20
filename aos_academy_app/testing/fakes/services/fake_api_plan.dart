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

mixin _FakePlan on _FakeApiBase {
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
    return null;
  }
}
