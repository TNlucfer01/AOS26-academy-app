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
        message = offlineErrorMessage,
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

  // Promote: a student is no longer on the level the screen showed
  static const levelChanged = 'LEVEL_CHANGED';

  // Competitions (#14): details.seatsLeft
  static const seatsFull = 'SEATS_FULL';

  // Assessments (#17): details.needed, have, missing; offers remove_students, buy_addon
  static const creditsShort = 'CREDITS_SHORT';

  // Shared backend validation, lookup, and state errors
  static const notFound = 'NOT_FOUND';
  static const invalid = 'INVALID';
  static const serverError = 'SERVER_ERROR';
  static const wrongPassword = 'WRONG_PASSWORD';
  static const weakPassword = 'WEAK_PASSWORD';
  static const samePassword = 'SAME_PASSWORD';
  static const notDraft = 'NOT_DRAFT';
  static const notRunning = 'NOT_RUNNING';
  static const alreadyStarted = 'ALREADY_STARTED';
  static const levelWithoutQuestions = 'LEVEL_WITHOUT_QUESTIONS';
  static const notOpen = 'NOT_OPEN';
  static const closed = 'CLOSED';
  static const razorpayNotSetUp = 'RAZORPAY_NOT_SET_UP';
  static const priceChanged = 'PRICE_CHANGED'; // the Quote changed since it was shown (#23)
  static const pendingExists = 'PENDING_EXISTS'; // a plan payment is already waiting (#23)
  static const invalidRegistrations = 'INVALID_REGISTRATIONS';
  static const invalidSlot = 'INVALID_SLOT';
  static const alreadyPaid = 'ALREADY_PAID';
  static const nameMismatch = 'NAME_MISMATCH';
  static const studentHasHistory = 'STUDENT_HAS_HISTORY';
}
