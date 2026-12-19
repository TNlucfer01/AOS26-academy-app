// AOS26: an error in the backend's shared format:
// { error: { code, message, field, ...extra facts } }.

import '../../../utils/command.dart';

class ApiException implements Exception {
  const ApiException({
    required this.status,
    required this.code,
    required this.message,
    this.field,
    this.details = const {},
  });

  /// A check the app makes itself before asking the server (empty field).
  const ApiException.invalid({required this.field, required this.message})
      : status = 400,
        code = ApiErrorCodes.required,
        details = const {};

  /// No answer from the server (no internet, server asleep).
  const ApiException.offline()
      : status = 0,
        code = ApiErrorCodes.offline,
        message = "Can't reach Abacus Online. Check your internet and try again.",
        field = null,
        details = const {};

  final int status;
  final String code;
  final String message;
  final String? field;

  /// Extra facts for the screen, e.g. retryAfterSeconds or reason.
  final Map<String, dynamic> details;

  /// The saved login no longer works: show the login screen again.
  bool get isLoggedOut => code == ApiErrorCodes.sessionExpired || code == ApiErrorCodes.notLoggedIn;

  /// Ways out the server offers with a refusal (#9): buy_addon,
  /// change_package, renew.
  List<String> get offers => ((details['offers'] as List?) ?? const []).cast<String>();

  /// When Send is short of credits (#17): needed, have and missing.
  int? get creditsNeeded => (details['needed'] as num?)?.toInt();
  int? get creditsHave => (details['have'] as num?)?.toInt();
  int? get creditsMissing => (details['missing'] as num?)?.toInt();

  /// Seats left when a registration asked for more (#14), or null.
  int? get seatsLeft => (details['seatsLeft'] as num?)?.toInt();

  /// The server could not be reached or failed: keep the login and retry.
  bool get isServerAway => code == ApiErrorCodes.offline || status >= 500;

  @override
  String toString() => 'ApiException($status $code: $message)';
}

/// Error codes the app reacts to. The server's `message` is always the words
/// shown; these codes only pick a special screen state.
abstract final class ApiErrorCodes {
  static const offline = 'OFFLINE';
  static const required = 'REQUIRED';
  static const sessionExpired = 'SESSION_EXPIRED';
  static const notLoggedIn = 'NOT_LOGGED_IN';

  // Login (backend controllers/academyAuth.controller.js)
  static const wrongLogin = 'WRONG_LOGIN';
  static const locked = 'ACCOUNT_LOCKED'; // details: retryAfterSeconds, lockedUntil
  static const paused = 'LOGIN_PAUSED'; // details: reason, markitechWhatsapp
  static const notPaid = 'NOT_PAID';

  // Refusals that offer a way out (details.offers)
  static const studentLimit = 'STUDENT_LIMIT';
  static const notActive = 'NOT_ACTIVE';

  // Competitions (#14): details.seatsLeft
  static const seatsFull = 'SEATS_FULL';

  // Assessments (#17): details.needed, have, missing; offers remove_students, buy_addon
  static const creditsShort = 'CREDITS_SHORT';
}

/// Shared helpers for reading backend errors from any [Command].
extension CommandApiError on Command<Object?> {
  /// The [ApiException] from the last failed run, or null.
  ApiException? get apiError => switch (error) {
        final ApiException e => e,
        _ => null,
      };

  /// The server's message for the last failure, a fallback for unexpected
  /// errors, or null if the command has not failed.
  String? get errorMessage => switch (error) {
        final ApiException e => e.message,
        null => null,
        _ => defaultErrorMessage,
      };

  /// The error message targeting [field], or null.
  String? fieldError(String field) {
    final e = apiError;
    return e?.field == field ? e?.message : null;
  }
}
