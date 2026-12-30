// AOS26: auth, session, home, and profile JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeAuth on _FakeApiBase {
  /// Emails a reset link was asked for, whether or not they exist.
  final List<String> resetRequests = [];
  int homeCalls = 0;
  int logoCalls = 0;

  /// Phones the server knows: Firebase token -> the login that registered it.
  final Map<String, String> _phones = {};

  /// The academy whose alerts this phone gets, or null. As on the server, a phone
  /// counts only while the login it registered with still works.
  int? alertsOn(String? phone) {
    final login = _phones[phone];
    return login == null || ended.contains(login) ? null : _tokens[login];
  }

  /// Set to make only the Home activity call fail (the tiles still load).
  bool activityFails = false;

  http.Response? _routePublicAuth(String method, String path, Map<String, dynamic> body) {
    if (method == 'POST' && path == '/auth/login') {
      loginCalls += 1;
      final email = body['email'] as String? ?? '';
      final password = body['password'] as String? ?? '';
      final a = _byEmail(email);
      if (a != null && a.locked) {
        return _jsonError(
          423,
          ApiErrorCodes.locked,
          'Too many tries. Try again in 15 minutes.',
          details: const {'retryAfterSeconds': 840},
        );
      }
      if (a == null || a.password != password) {
        if (a != null && ++a.wrongTries >= 5) {
          a.locked = true;
          return _jsonError(
            423,
            ApiErrorCodes.locked,
            'Too many tries. Try again in 15 minutes.',
            details: const {'retryAfterSeconds': 900},
          );
        }
        return _jsonError(401, ApiErrorCodes.wrongLogin, 'Wrong email or password.');
      }
      if (!a.paidYet) {
        return _jsonError(
          403,
          ApiErrorCodes.notPaid,
          "This academy hasn't paid for its first plan yet. Please contact Markitech.",
        );
      }
      if (a.pausedReason != null) {
        return _jsonError(
          403,
          ApiErrorCodes.paused,
          'Markitech has paused this login.',
          details: {'reason': a.pausedReason, 'markitechWhatsapp': markitechWhatsapp},
        );
      }
      a.wrongTries = 0;
      final token = 'token-${a.id}-${_tokens.length}';
      _tokens[token] = a.id;
      return _jsonOk(WireFixtures.login(token, a));
    }

    if (method == 'POST' && path == '/auth/forgot-password') {
      resetRequests.add(body['email'] as String? ?? '');
      return _jsonOk(const {'ok': true});
    }

    return null;
  }

  http.Response? _routeAuth(String method, String path, Map<String, dynamic> body, FakeAcademy a, String login) {
    if (method == 'GET' && path == '/auth/me') {
      return _jsonOk({'academy': WireFixtures.academy(a)});
    }

    if (method == 'PUT' && path == '/phone') {
      _phones[body['token'] as String] = login;
      return _jsonOk(const {'ok': true});
    }

    if (method == 'GET' && path == '/home') {
      homeCalls += 1;
      return _jsonOk({'home': WireFixtures.homeSummary(a)});
    }

    if (method == 'GET' && path == '/home/activity') {
      if (activityFails) {
        return _jsonError(500, ApiErrorCodes.serverError, 'Something went wrong.');
      }
      return _jsonOk({'activity': WireFixtures.homeActivity(a.activity)});
    }

    if (method == 'GET' && path == '/home/today') {
      return _jsonOk({'today': WireFixtures.homeToday(a.today)});
    }

    if (method == 'GET' && path == '/profile/logo') {
      logoCalls += 1;
      return _jsonOk({'logoUrl': a.logoUrl});
    }

    if (method == 'GET' && path == '/profile') {
      return _jsonOk(WireFixtures.profile(a, markitechWhatsapp: markitechWhatsapp));
    }

    if (method == 'POST' && path == '/auth/change-password') {
      final currentPassword = body['currentPassword'] as String? ?? '';
      final newPassword = body['newPassword'] as String? ?? '';
      if (a.password != currentPassword) {
        return _jsonError(
          400,
          ApiErrorCodes.wrongPassword,
          "That isn't your current password.",
          field: 'currentPassword',
        );
      }
      if (newPassword.length < 10) {
        return _jsonError(400, ApiErrorCodes.weakPassword, 'Use at least 10 characters.', field: 'newPassword');
      }
      if (newPassword == currentPassword) {
        return _jsonError(
          400,
          ApiErrorCodes.samePassword,
          'Choose a password you are not using now.',
          field: 'newPassword',
        );
      }
      resetPasswordByLink(a.id, newPassword);
      final token = 'token-${a.id}-${_tokens.length}';
      _tokens[token] = a.id;
      return _jsonOk({'token': token});
    }

    return null;
  }

  /// Like the academy using the emailed link: a new password, and every
  /// older token stops working.
  void resetPasswordByLink(int academyId, String newPassword) {
    academies.firstWhere((a) => a.id == academyId).password = newPassword;
    _tokens.forEach((token, id) {
      if (id == academyId) ended.add(token);
    });
  }

  /// A token for [academyId] as if another phone logged in, for tests.
  String loginOnAnotherPhone(int academyId) {
    final token = 'token-$academyId-${_tokens.length}';
    _tokens[token] = academyId;
    return token;
  }

  /// True while [token] still opens the academy's data.
  bool isTokenActive(String token) => _tokens.containsKey(token) && !ended.contains(token);

  /// Like the owner sending a new login: every token so far stops working.
  void endAllSessions() => ended.addAll(_tokens.keys);
}
