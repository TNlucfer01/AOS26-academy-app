// AOS26: what the Academy app asks the backend (TNlucfer01/AOS26, /api/academy).
//
// Screens only see this interface. The real one talks HTTP
// (http_academy_api.dart); widget tests use a fake one (test/fakes/), so
// every screen can be tested without a server (seam 2).

/// The academy that is logged in, as the server sends it.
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

/// A good login: the token to keep on the phone and the academy.
class LoginResult {
  const LoginResult({required this.token, required this.academy});

  final String token;
  final Academy academy;
}

/// An error in the backend's shared format: { error: { code, message, field, ... } }.
class ApiException implements Exception {
  const ApiException({
    required this.status,
    required this.code,
    required this.message,
    this.field,
    this.details = const {},
  });

  final int status;
  final String code;
  final String message;
  final String? field;

  /// Extra facts for the screen, e.g. retryAfterSeconds or reason.
  final Map<String, dynamic> details;

  /// The saved login no longer works: show the login screen again.
  bool get isLoggedOut => code == 'SESSION_EXPIRED' || code == 'NOT_LOGGED_IN';

  /// No answer from the server (no internet, server asleep).
  static const offlineCode = 'OFFLINE';

  @override
  String toString() => 'ApiException($status $code: $message)';
}

/// Login answer codes the login screen handles.
abstract final class LoginCodes {
  static const wrongLogin = 'WRONG_LOGIN';
  static const locked = 'ACCOUNT_LOCKED'; // details: retryAfterSeconds, lockedUntil
  static const paused = 'LOGIN_PAUSED'; // details: reason, markitechWhatsapp
  static const notPaid = 'NOT_PAID';
}

abstract class AcademyApi {
  /// POST /api/academy/auth/login. Throws [ApiException] when it's refused.
  Future<LoginResult> login({required String email, required String password});

  /// GET /api/academy/auth/me with [token]. Throws [ApiException] when the
  /// token no longer works ([ApiException.isLoggedOut]) or the server can't
  /// be reached.
  Future<Academy> me(String token);
}
