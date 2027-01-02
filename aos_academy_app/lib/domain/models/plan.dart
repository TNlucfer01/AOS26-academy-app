// AOS26: Plan and payments (ticket #22): the package, end date, students
// used and limit, credits with their history, and the payments.

import 'payment.dart';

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
    this.assessmentId,
  });

  final int id;

  /// The test these credits went to or came back from; null for other
  /// changes, and from an older server.
  final int? assessmentId;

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
        assessmentId: (json['assessmentId'] as num?)?.toInt(),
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
    this.startsAt,
    this.endsAt,
  });

  final int months;
  final int baseAmountPaise;
  final int gstPaise;

  /// What the academy pays: price x months + 18% GST.
  final int amountPaise;
  final int credits;
  final DateTime? startsAt;
  final DateTime? endsAt;

  factory RenewOption.fromJson(Map<String, dynamic> json) => RenewOption(
        months: (json['months'] as num).toInt(),
        baseAmountPaise: (json['baseAmountPaise'] as num).toInt(),
        gstPaise: (json['gstPaise'] as num).toInt(),
        amountPaise: (json['amountPaise'] as num).toInt(),
        credits: (json['credits'] as num).toInt(),
        startsAt: json['startsAt'] == null ? null : DateTime.parse(json['startsAt'] as String),
        endsAt: json['endsAt'] == null ? null : DateTime.parse(json['endsAt'] as String),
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
    this.lastMonths,
  });

  final String packageName;
  final List<RenewOption> options;

  /// How long they took last time, or null on an older server.
  final int? lastMonths;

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
        lastMonths: (json['lastMonths'] as num?)?.toInt(),
      );
}

/// A package to change to now (#24), with the Quote for the days left.
class PackageChoice {
  const PackageChoice({
    required this.id,
    required this.name,
    required this.studentLimit,
    required this.creditsPerMonth,
    required this.current,
    required this.baseAmountPaise,
    required this.gstPaise,
    required this.amountPaise,
    required this.creditsChange,
    required this.studentsFit,
    this.overLimitWarning,
  });

  final int id;
  final String name;
  final int studentLimit;
  final int creditsPerMonth;

  /// The package the academy is on now.
  final bool current;
  final int baseAmountPaise;
  final int gstPaise;

  /// What changing now costs: 0 for a smaller package (no refunds).
  final int amountPaise;

  /// Credits added (or taken back) for the days left. Less than 0 is only
  /// exact when [PackageChoices.creditsLeft] came with it.
  final int creditsChange;

  /// False when the academy has more students than [studentLimit].
  final bool studentsFit;

  /// The server's words when the students don't fit, or null.
  final String? overLimitWarning;

  factory PackageChoice.fromJson(Map<String, dynamic> json) {
    final quote = json['quote'] as Map<String, dynamic>;
    return PackageChoice(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      studentLimit: (json['studentLimit'] as num).toInt(),
      creditsPerMonth: (json['creditsPerMonth'] as num).toInt(),
      current: json['current'] as bool? ?? false,
      baseAmountPaise: (quote['baseAmountPaise'] as num).toInt(),
      gstPaise: (quote['gstPaise'] as num).toInt(),
      amountPaise: (quote['amountPaise'] as num).toInt(),
      creditsChange: (quote['creditsChange'] as num?)?.toInt() ?? 0,
      studentsFit: quote['studentsFit'] as bool? ?? true,
      overLimitWarning: json['overLimitWarning'] as String?,
    );
  }
}

class PackageChoices {
  const PackageChoices({required this.packages, required this.daysLeft, this.planEndsAt, this.creditsLeft});

  final List<PackageChoice> packages;
  final int daysLeft;

  /// The end date, which a package change keeps.
  final DateTime? planEndsAt;

  /// The credits left now, or null on an older server.
  final int? creditsLeft;

  factory PackageChoices.fromJson(Map<String, dynamic> json) => PackageChoices(
        packages: [
          for (final p in json['packages'] as List<dynamic>) PackageChoice.fromJson(p as Map<String, dynamic>),
        ],
        daysLeft: (json['daysLeft'] as num?)?.toInt() ?? 0,
        planEndsAt: json['planEndsAt'] == null ? null : DateTime.parse(json['planEndsAt'] as String),
        creditsLeft: (json['creditsLeft'] as num?)?.toInt(),
      );
}

/// What Change package did: applied at once (nothing to pay), or a payment
/// to pay first.
class PackageChange implements HasPayLink {
  const PackageChange({required this.paymentId, required this.amountPaise, required this.applied, this.url, this.checkout});

  @override
  final int paymentId;
  final int amountPaise;
  final bool applied;
  @override
  final Uri? url;
  @override
  final Map<String, dynamic>? checkout;

  factory PackageChange.fromJson(Map<String, dynamic> json) => PackageChange(
        paymentId: (json['paymentId'] as num).toInt(),
        amountPaise: (json['amountPaise'] as num).toInt(),
        applied: json['applied'] as bool? ?? false,
        url: json['url'] == null ? null : Uri.parse(json['url'] as String),
        checkout: json['checkout'] as Map<String, dynamic>?,
      );
}

/// An add-on on offer (#24): extra students or credits, at its price + 18% GST.
class AddonChoice {
  const AddonChoice({
    required this.id,
    required this.name,
    required this.extraStudents,
    required this.extraCredits,
    required this.baseAmountPaise,
    required this.gstPaise,
    required this.amountPaise,
  });

  final int id;
  final String name;
  final int extraStudents;
  final int extraCredits;
  final int baseAmountPaise;
  final int gstPaise;
  final int amountPaise;

  factory AddonChoice.fromJson(Map<String, dynamic> json) => AddonChoice(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        extraStudents: (json['extraStudents'] as num?)?.toInt() ?? 0,
        extraCredits: (json['extraCredits'] as num?)?.toInt() ?? 0,
        baseAmountPaise: (json['baseAmountPaise'] as num).toInt(),
        gstPaise: (json['gstPaise'] as num).toInt(),
        amountPaise: (json['amountPaise'] as num).toInt(),
      );
}
