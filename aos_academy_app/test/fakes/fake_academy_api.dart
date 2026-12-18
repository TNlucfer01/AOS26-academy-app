// AOS26: a fake AcademyApi for widget tests (seam 2). It answers like the
// backend (TNlucfer01/AOS26 back/src/controllers/academyAuth.controller.js),
// from a few pretend academies kept in memory.

import 'package:aos_academy_app/api/academy_api.dart';

class FakeAcademy {
  FakeAcademy({
    required this.id,
    required this.name,
    required this.email,
    required this.password,
    this.standing = 'active',
    this.paidYet = true,
    this.pausedReason,
  });

  final int id;
  final String name;
  final String email;
  String password;
  String standing;
  bool paidYet;
  String? pausedReason;
  int wrongTries = 0;
  bool locked = false;

  Academy toAcademy() => Academy(
        id: id,
        name: name,
        email: email,
        standing: standing,
        standingWords: standing == 'expired' ? 'Expired' : 'Active',
        planEndsAt: DateTime.utc(2027, 1, 31),
      );
}

class FakeAcademyApi implements AcademyApi {
  FakeAcademyApi({List<FakeAcademy>? academies, this.markitechWhatsapp = '+91 98765 43210'})
      : academies = academies ??
            [
              FakeAcademy(id: 1, name: 'Sri Abacus', email: 'sri@abacus.test', password: 'right password'),
              FakeAcademy(id: 2, name: 'Star Abacus', email: 'star@abacus.test', password: 'star password'),
            ];

  final List<FakeAcademy> academies;
  final String? markitechWhatsapp;

  /// Set to make every call fail as if the phone had no internet.
  bool offline = false;

  /// Tokens the fake handed out, and which ones it has ended.
  final Map<String, int> _tokens = {};
  final Set<String> ended = {};
  int loginCalls = 0;

  FakeAcademy? _byEmail(String email) {
    for (final a in academies) {
      if (a.email.toLowerCase() == email.toLowerCase()) return a;
    }
    return null;
  }

  void _checkOnline() {
    if (offline) {
      throw const ApiException(status: 0, code: ApiException.offlineCode, message: "Can't reach Abacus Online.");
    }
  }

  @override
  Future<LoginResult> login({required String email, required String password}) async {
    loginCalls += 1;
    _checkOnline();
    final a = _byEmail(email);
    if (a != null && a.locked) {
      throw const ApiException(
        status: 423,
        code: LoginCodes.locked,
        message: 'Too many tries. Try again in 15 minutes.',
        details: {'retryAfterSeconds': 840},
      );
    }
    if (a == null || a.password != password) {
      if (a != null && ++a.wrongTries >= 5) {
        a.locked = true;
        throw const ApiException(
          status: 423,
          code: LoginCodes.locked,
          message: 'Too many tries. Try again in 15 minutes.',
          details: {'retryAfterSeconds': 900},
        );
      }
      throw const ApiException(status: 401, code: LoginCodes.wrongLogin, message: 'Wrong email or password.');
    }
    if (!a.paidYet) {
      throw const ApiException(
        status: 403,
        code: LoginCodes.notPaid,
        message: "This academy hasn't paid for its first plan yet. Please contact Markitech.",
      );
    }
    if (a.pausedReason != null) {
      throw ApiException(
        status: 403,
        code: LoginCodes.paused,
        message: 'Markitech has paused this login.',
        details: {'reason': a.pausedReason, 'markitechWhatsapp': markitechWhatsapp},
      );
    }
    a.wrongTries = 0;
    final token = 'token-${a.id}-${_tokens.length}';
    _tokens[token] = a.id;
    return LoginResult(token: token, academy: a.toAcademy());
  }

  @override
  Future<Academy> me(String token) async {
    _checkOnline();
    final id = _tokens[token];
    if (id == null || ended.contains(token)) {
      throw const ApiException(
        status: 401,
        code: 'SESSION_EXPIRED',
        message: 'Your session has ended. Please log in again.',
      );
    }
    return academies.firstWhere((a) => a.id == id).toAcademy();
  }

  /// Like the owner sending a new login: every token so far stops working.
  void endAllSessions() => ended.addAll(_tokens.keys);
}
