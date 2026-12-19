// AOS26: the top of Home (A-05, ticket #6): the tiles and the plan standing.
// The server decides the standing and words the warning and the expired
// message (AD-4); the app only shows them.

class HomeSummary {
  const HomeSummary({
    required this.academyName,
    required this.standing,
    required this.studentsUsed,
    required this.studentLimit,
    required this.creditsLeft,
    required this.creditsTotal,
    required this.daysLeft,
    this.planEndsAt,
    this.planWarning,
    this.expiredMessage,
  });

  final String academyName;

  /// active | expired
  final String standing;
  final int studentsUsed;
  final int studentLimit;
  final int creditsLeft;
  final int creditsTotal;
  final int daysLeft;
  final DateTime? planEndsAt;

  /// Shown on Home from 7 days before the plan ends.
  final String? planWarning;

  /// Shown on a banner with Renew on every tab once the plan has ended.
  final String? expiredMessage;

  bool get isExpired => standing == 'expired';

  factory HomeSummary.fromJson(Map<String, dynamic> json) {
    final h = json['home'] as Map<String, dynamic>;
    int n(String key) => (h[key] as num?)?.toInt() ?? 0;
    return HomeSummary(
      academyName: h['academyName'] as String? ?? '',
      standing: h['standing'] as String,
      studentsUsed: n('studentsUsed'),
      studentLimit: n('studentLimit'),
      creditsLeft: n('creditsLeft'),
      creditsTotal: n('creditsTotal'),
      daysLeft: n('daysLeft'),
      planEndsAt: h['planEndsAt'] == null ? null : DateTime.parse(h['planEndsAt'] as String),
      planWarning: h['planWarning'] as String?,
      expiredMessage: h['expiredMessage'] as String?,
    );
  }
}
