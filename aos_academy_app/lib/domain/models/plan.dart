// AOS26: Plan and payments (ticket #22): the package, end date, students
// used and limit, credits with their history, and the payments.

class PlanSummary {
  const PlanSummary({
    required this.standing,
    required this.studentsUsed,
    required this.studentLimit,
    required this.creditsTotal,
    required this.creditsUsed,
    required this.creditsHeld,
    required this.creditsLeft,
    required this.daysLeft,
    this.packageId,
    this.packageName,
    this.planEndsAt,
    this.planWarning,
    this.expiredMessage,
  });

  final int? packageId;
  final String? packageName;

  /// active | expired
  final String standing;
  final DateTime? planEndsAt;
  final int daysLeft;
  final int studentsUsed;
  final int studentLimit;
  final int creditsTotal;
  final int creditsUsed;

  /// Held by running assessments until they close.
  final int creditsHeld;
  final int creditsLeft;

  /// The server's words when the plan ends soon, or has ended.
  final String? planWarning;
  final String? expiredMessage;

  bool get expired => standing == 'expired';

  factory PlanSummary.fromJson(Map<String, dynamic> json) => PlanSummary(
        packageId: (json['packageId'] as num?)?.toInt(),
        packageName: json['packageName'] as String?,
        standing: json['standing'] as String,
        planEndsAt: json['planEndsAt'] == null ? null : DateTime.parse(json['planEndsAt'] as String),
        daysLeft: (json['daysLeft'] as num?)?.toInt() ?? 0,
        studentsUsed: (json['studentsUsed'] as num).toInt(),
        studentLimit: (json['studentLimit'] as num).toInt(),
        creditsTotal: (json['creditsTotal'] as num).toInt(),
        creditsUsed: (json['creditsUsed'] as num?)?.toInt() ?? 0,
        creditsHeld: (json['creditsHeld'] as num?)?.toInt() ?? 0,
        creditsLeft: (json['creditsLeft'] as num).toInt(),
        planWarning: json['planWarning'] as String?,
        expiredMessage: json['expiredMessage'] as String?,
      );
}

/// One change to the credit pool, with the balance after it.
class CreditChange {
  const CreditChange({
    required this.id,
    required this.change,
    required this.reasonText,
    required this.balanceAfter,
    required this.createdAt,
  });

  final int id;

  /// Credits added (positive) or spent (negative).
  final int change;
  final String reasonText;
  final int balanceAfter;
  final DateTime createdAt;

  factory CreditChange.fromJson(Map<String, dynamic> json) => CreditChange(
        id: (json['id'] as num).toInt(),
        change: (json['change'] as num).toInt(),
        reasonText: json['reasonText'] as String? ?? '',
        balanceAfter: (json['balanceAfter'] as num).toInt(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

/// A payment in the list: what it was for, how much, and where it stands.
class PlanPayment {
  const PlanPayment({
    required this.id,
    required this.description,
    required this.amountPaise,
    required this.status,
    required this.statusWords,
    required this.createdAt,
    this.paidAt,
  });

  final int id;

  /// "Renew · Standard", "Add-on · +500 credits"
  final String description;
  final int amountPaise;

  /// pending | paid | failed
  final String status;
  final String statusWords;
  final DateTime createdAt;
  final DateTime? paidAt;

  bool get isPaid => status == 'paid';
  bool get isPending => status == 'pending';

  factory PlanPayment.fromJson(Map<String, dynamic> json) => PlanPayment(
        id: (json['id'] as num).toInt(),
        description: json['description'] as String? ?? json['purpose'] as String,
        amountPaise: (json['amountPaise'] as num).toInt(),
        status: json['status'] as String,
        statusWords: json['statusWords'] as String? ?? json['status'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        paidAt: json['paidAt'] == null ? null : DateTime.parse(json['paidAt'] as String),
      );
}

class PlanPage {
  const PlanPage({required this.plan, required this.creditHistory, required this.payments});

  final PlanSummary plan;
  final List<CreditChange> creditHistory;
  final List<PlanPayment> payments;

  factory PlanPage.fromJson(Map<String, dynamic> json) => PlanPage(
        plan: PlanSummary.fromJson(json['plan'] as Map<String, dynamic>),
        creditHistory: [
          for (final h in json['creditHistory'] as List<dynamic>) CreditChange.fromJson(h as Map<String, dynamic>),
        ],
        payments: [for (final p in json['payments'] as List<dynamic>) PlanPayment.fromJson(p as Map<String, dynamic>)],
      );
}

/// One renewal length and what it costs and gives (the Quote, D-76).
class RenewOption {
  const RenewOption({
    required this.months,
    required this.baseAmountPaise,
    required this.gstPaise,
    required this.amountPaise,
    required this.credits,
  });

  final int months;
  final int baseAmountPaise;
  final int gstPaise;

  /// What the academy pays: price x months + 18% GST.
  final int amountPaise;
  final int credits;

  factory RenewOption.fromJson(Map<String, dynamic> json) => RenewOption(
        months: (json['months'] as num).toInt(),
        baseAmountPaise: (json['baseAmountPaise'] as num).toInt(),
        gstPaise: (json['gstPaise'] as num).toInt(),
        amountPaise: (json['amountPaise'] as num).toInt(),
        credits: (json['credits'] as num).toInt(),
      );
}

/// Renew the plan (#23): the Quote for each length on the academy's package.
class RenewQuote {
  const RenewQuote({
    required this.packageName,
    required this.options,
    required this.daysLeft,
    required this.creditsLeft,
    this.creditsWarning,
  });

  final String packageName;
  final List<RenewOption> options;

  /// Days left on the plan now; they carry over to the new plan.
  final int daysLeft;
  final int creditsLeft;

  /// "Your 340 credits left will end when the new plan starts.", or null.
  final String? creditsWarning;

  factory RenewQuote.fromJson(Map<String, dynamic> json) => RenewQuote(
        packageName: json['packageName'] as String,
        options: [for (final o in json['options'] as List<dynamic>) RenewOption.fromJson(o as Map<String, dynamic>)],
        daysLeft: (json['daysLeft'] as num?)?.toInt() ?? 0,
        creditsLeft: (json['creditsLeft'] as num?)?.toInt() ?? 0,
        creditsWarning: json['creditsWarning'] as String?,
      );
}
