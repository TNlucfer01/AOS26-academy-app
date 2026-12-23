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
    this.assessmentId,
    required this.balanceAfter,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.utc(2026, 12, 1, 5);

  final int id;
  final int academyId;
  final int change;
  final String reasonText;
  final int? assessmentId;
  final int balanceAfter;
  final DateTime createdAt;
}

/// A package the fake server offers (#24).
class FakePackage {
  FakePackage(this.id, this.name, {required this.pricePerMonthPaise, required this.studentLimit, required this.creditsPerMonth});

  final int id;
  final String name;
  int pricePerMonthPaise;
  final int studentLimit;
  final int creditsPerMonth;
}

/// An add-on the fake server offers (#24).
class FakeAddon {
  FakeAddon(this.id, this.name, {required this.pricePaise, this.extraStudents = 0, this.extraCredits = 0});

  final int id;
  final String name;
  int pricePaise;
  final int extraStudents;
  final int extraCredits;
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

  /// Packages on offer; Standard (1) is every fake academy's package.
  final List<FakePackage> packages = [
    FakePackage(2, 'Starter', pricePerMonthPaise: 50000, studentLimit: 10, creditsPerMonth: 50),
    FakePackage(1, 'Standard', pricePerMonthPaise: 100000, studentLimit: 50, creditsPerMonth: 200),
    FakePackage(3, 'Pro', pricePerMonthPaise: 200000, studentLimit: 200, creditsPerMonth: 500),
  ];

  /// Add-ons on offer.
  final List<FakeAddon> addons = [
    FakeAddon(1, '+500 credits', pricePaise: 50000, extraCredits: 500),
    FakeAddon(2, '+20 students', pricePaise: 40000, extraStudents: 20),
  ];

  /// Package changes and add-ons waiting for payment, by payment id.
  final Map<int, ({int academyId, int packageId})> packageChanges = {};
  final Map<int, ({int academyId, int addonId})> addonBuys = {};

  /// Every Change package and Buy add-on sent, in order.
  final List<({int packageId, int expectedAmountPaise})> changeCalls = [];
  final List<({int addonId, int expectedAmountPaise})> addonCalls = [];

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
    FakeCreditChange(id: 2, academyId: 1, change: -35, reasonText: 'Assessment: Weekly 12', balanceAfter: 165, assessmentId: 10),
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

  /// The days left, as the fake plan has them.
  int _daysLeft(FakeAcademy a) => a.standing == 'expired' ? 0 : 30;

  /// The Quote for changing [a] to [to] now, as on the server.
  ({int base, int gst, int amount, int credits, bool fits}) _changeQuote(FakeAcademy a, FakePackage to) {
    final from = packages.firstWhere((p) => p.id == a.packageId);
    final days = _daysLeft(a);
    final diff = (to.pricePerMonthPaise - from.pricePerMonthPaise) * days / 30;
    final base = diff <= 0 ? 0 : (diff / 100).round() * 100;
    final credits = ((to.creditsPerMonth - from.creditsPerMonth) * days / 30).round();
    return (base: base, gst: _withGst(base) - base, amount: _withGst(base), credits: credits, fits: a.studentsUsed <= to.studentLimit);
  }

  void _applyPackage(FakeAcademy a, FakePackage to, int credits) {
    a
      ..packageId = to.id
      ..packageName = to.name
      ..studentLimit = to.studentLimit
      ..creditsTotal = a.creditsTotal + credits
      ..creditsLeft = a.creditsLeft + credits;
  }

  /// What Razorpay's webhook does for a package change: the new limits now.
  void settlePackageChange(int paymentId) {
    settlePayment(paymentId);
    final c = packageChanges.remove(paymentId)!;
    final a = academies.firstWhere((x) => x.id == c.academyId);
    final to = packages.firstWhere((p) => p.id == c.packageId);
    _applyPackage(a, to, _changeQuote(a, to).credits);
    for (final p in planPayments.where((p) => p.id == paymentId)) {
      p.status = 'paid';
    }
  }

  /// What Razorpay's webhook does for an add-on: extra students or credits.
  void settleAddon(int paymentId) {
    settlePayment(paymentId);
    final b = addonBuys.remove(paymentId)!;
    final a = academies.firstWhere((x) => x.id == b.academyId);
    final addon = addons.firstWhere((x) => x.id == b.addonId);
    a
      ..studentLimit = a.studentLimit + addon.extraStudents
      ..creditsTotal = a.creditsTotal + addon.extraCredits
      ..creditsLeft = a.creditsLeft + addon.extraCredits;
    for (final p in planPayments.where((p) => p.id == paymentId)) {
      p.status = 'paid';
    }
  }

  /// A waiting payment in the payments list and the payment the app follows.
  int _openFakePayment(FakeAcademy a, String description, int amount) {
    final id = 600 + payments.length;
    payments[id] = (
      academyId: a.id,
      competitionId: null,
      registrationIds: const [],
      amountPaise: amount,
      state: PaymentState.waiting,
    );
    planPayments.insert(
      0,
      FakePlanPayment(
        id: id,
        academyId: a.id,
        description: description,
        amountPaise: amount,
        status: 'pending',
        createdAt: DateTime.utc(2027, 1, 10, 5),
      ),
    );
    return id;
  }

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
                'assessmentId': h.assessmentId,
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
      final daysLeft = a.standing == 'expired' ? 0 : 30;
      // Today in the fake is 1 Jan 2027 (30 days before the plan ends on 31 Jan).
      final today = DateTime.utc(2027, 1, 1, 4, 30);
      DateTime endsAfter(int months) =>
          DateTime.utc(today.year, today.month + months, today.day, today.hour, today.minute)
              .add(Duration(days: daysLeft));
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
              if (sendRenewDates) 'startsAt': today.toIso8601String(),
              if (sendRenewDates) 'endsAt': endsAfter(months).toIso8601String(),
            },
        ],
        'daysLeft': daysLeft,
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
      final id = _openFakePayment(a, 'Renew · ${a.packageName}', amount);
      renewals[id] = (academyId: a.id, months: months);
      return _jsonOk(WireFixtures.payLink(id, 'https://rzp.io/i/fake$id', amount), 201);
    }
    if (method == 'GET' && path == '/plan/packages') {
      return _jsonOk({
        'planEndsAt': a.planEndsAt.toUtc().toIso8601String(),
        'daysLeft': _daysLeft(a),
        'studentsUsed': a.studentsUsed,
        'packages': [
          for (final p in packages)
            () {
              final q = _changeQuote(a, p);
              return {
                'id': p.id,
                'name': p.name,
                'studentLimit': p.studentLimit,
                'creditsPerMonth': p.creditsPerMonth,
                'pricePerMonthPaise': p.pricePerMonthPaise,
                'current': p.id == a.packageId,
                'quote': {
                  'baseAmountPaise': q.base,
                  'gstPaise': q.gst,
                  'amountPaise': q.amount,
                  'creditsChange': q.credits,
                  'studentsFit': q.fits,
                },
                'overLimitWarning': q.fits ? null : _overLimit(a, p),
              };
            }(),
        ],
      });
    }

    if (method == 'POST' && path == '/plan/change-package') {
      final packageId = (body['packageId'] as num?)?.toInt() ?? 0;
      final expected = (body['expectedAmountPaise'] as num?)?.toInt() ?? -1;
      changeCalls.add((packageId: packageId, expectedAmountPaise: expected));
      if (a.standing == 'expired') return _notActive('change package now');
      final to = packages.where((p) => p.id == packageId).firstOrNull;
      if (to == null) return _jsonError(400, ApiErrorCodes.required, 'Choose a package.', field: 'packageId');
      final q = _changeQuote(a, to);
      if (!q.fits) return _jsonError(409, 'STUDENTS_DONT_FIT', _overLimit(a, to), field: 'packageId');
      if (expected != q.amount) {
        return _jsonError(409, ApiErrorCodes.priceChanged, 'The price changed, check it again.', field: 'expectedAmountPaise');
      }
      if (q.amount == 0) {
        _applyPackage(a, to, q.credits);
        planPayments.insert(
          0,
          FakePlanPayment(id: 650, academyId: a.id, description: 'Change package · ${to.name}', amountPaise: 0),
        );
        return _jsonOk({'paymentId': 650, 'url': null, 'amountPaise': 0, 'applied': true}, 201);
      }
      if (!razorpayReady) return _jsonError(503, ApiErrorCodes.razorpayNotSetUp, 'Online payment is not set up.');
      final id = _openFakePayment(a, 'Change package · ${to.name}', q.amount);
      packageChanges[id] = (academyId: a.id, packageId: to.id);
      return _jsonOk({'paymentId': id, 'url': 'https://rzp.io/i/fake$id', 'amountPaise': q.amount, 'applied': false}, 201);
    }

    if (method == 'GET' && path == '/plan/addons') {
      return _jsonOk({
        'addons': [
          for (final x in addons)
            {
              'id': x.id,
              'name': x.name,
              'extraStudents': x.extraStudents,
              'extraCredits': x.extraCredits,
              'baseAmountPaise': x.pricePaise,
              'gstPaise': _withGst(x.pricePaise) - x.pricePaise,
              'amountPaise': _withGst(x.pricePaise),
            },
        ],
      });
    }

    if (method == 'POST' && path == '/plan/addons') {
      final addonId = (body['addonId'] as num?)?.toInt() ?? 0;
      final expected = (body['expectedAmountPaise'] as num?)?.toInt() ?? -1;
      addonCalls.add((addonId: addonId, expectedAmountPaise: expected));
      if (a.standing == 'expired') return _notActive('buy add-ons');
      final addon = addons.where((x) => x.id == addonId).firstOrNull;
      if (addon == null) return _jsonError(400, ApiErrorCodes.required, 'Choose an add-on.', field: 'addonId');
      final amount = _withGst(addon.pricePaise);
      if (expected != amount) {
        return _jsonError(409, ApiErrorCodes.priceChanged, 'The price changed, check it again.', field: 'expectedAmountPaise');
      }
      if (!razorpayReady) return _jsonError(503, ApiErrorCodes.razorpayNotSetUp, 'Online payment is not set up.');
      final id = _openFakePayment(a, 'Add-on · ${addon.name}', amount);
      addonBuys[id] = (academyId: a.id, addonId: addon.id);
      return _jsonOk(WireFixtures.payLink(id, 'https://rzp.io/i/fake$id', amount), 201);
    }
    return null;
  }

  String _overLimit(FakeAcademy a, FakePackage p) =>
      'You have ${a.studentsUsed} students and ${p.name} allows ${p.studentLimit}. '
      'Move to ${p.name} once you have ${p.studentLimit} or fewer, or ask Markitech to change it at your next renewal.';
}
