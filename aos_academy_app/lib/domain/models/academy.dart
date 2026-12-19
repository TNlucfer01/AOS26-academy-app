// AOS26: the academy that is logged in, as the server sends it.

class Academy {
  const Academy({
    required this.id,
    required this.name,
    required this.email,
    required this.standing,
    required this.standingWords,
    this.planEndsAt,
  });

  final int id;
  final String name;
  final String email;

  /// active | expired (a paused or not-paid academy never logs in, AD-4).
  final String standing;
  final String standingWords;
  final DateTime? planEndsAt;

  bool get isExpired => standing == 'expired';

  factory Academy.fromJson(Map<String, dynamic> json) => Academy(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String,
        email: json['email'] as String,
        standing: json['standing'] as String,
        standingWords: json['standingWords'] as String? ?? '',
        planEndsAt: json['planEndsAt'] == null ? null : DateTime.parse(json['planEndsAt'] as String),
      );
}
