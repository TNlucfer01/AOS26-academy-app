// AOS26: auth, session, home, and profile JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeAuth on _FakeApiBase {
  /// Emails a reset link was asked for, whether or not they exist.
  final List<String> resetRequests = [];
  int homeCalls = 0;

  /// Set to make only the Home activity call fail (the tiles still load).
  bool activityFails = false;

  Map<String, dynamic> _academyJson(FakeAcademy a) => {
        'id': a.id,
        'name': a.name,
        'email': a.email,
        'standing': a.standing,
        'standingWords': a.standing == 'expired' ? 'Expired' : 'Active',
        'planEndsAt': a.planEndsAt.toUtc().toIso8601String(),
      };

  Map<String, dynamic> _activityJson(HomeActivity activity) => {
        'needsYou': {
          'waitingApproval': [
            for (final s in activity.waitingApproval)
              {
                'id': s.id,
                'name': s.name,
                'level': s.level,
                'levelName': s.levelName,
              },
          ],
          'unpaidEntries': [
            for (final c in activity.unpaidEntries)
              {
                'competitionId': c.competitionId,
                'competitionName': c.competitionName,
                'entries': c.entries,
                'amountPaise': c.amountPaise,
              },
          ],
        },
        if (activity.lastTest case final last?)
          'lastTest': {
            'id': last.id,
            'name': last.name,
            'sentAt': last.sentAt?.toUtc().toIso8601String(),
            'levels': [
              for (final l in last.levels)
                {
                  'level': l.level,
                  'levelName': l.levelName,
                  'took': l.took,
                  'averageAccuracy': l.averageAccuracy,
                },
            ],
          },
        'topStudents': [
          for (final s in activity.topStudents)
            {
              'level': s.level,
              'levelName': s.levelName,
              'studentId': s.studentId,
              'name': s.name,
              'averageAccuracy': s.averageAccuracy,
              'tests': s.tests,
            },
        ],
        'recentAssessments': [
          for (final t in activity.recentAssessments)
            {
              'id': t.id,
              'name': t.name,
              'statusWords': t.statusWords,
              'running': t.running,
              'assigned': t.assigned,
              'took': t.took,
              'averageScore': t.averageScore,
            },
        ],
      };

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
      return _jsonOk({'token': token, 'academy': _academyJson(a)});
    }

    if (method == 'POST' && path == '/auth/forgot-password') {
      resetRequests.add(body['email'] as String? ?? '');
      return _jsonOk(const {});
    }

    return null;
  }

  http.Response? _routeAuth(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/auth/me') {
      return _jsonOk({'academy': _academyJson(a)});
    }

    if (method == 'GET' && path == '/home') {
      homeCalls += 1;
      return _jsonOk({
        'home': {
          'academyName': a.name,
          'standing': a.standing,
          'studentsUsed': a.studentsUsed,
          'studentLimit': a.studentLimit,
          'creditsLeft': a.creditsLeft,
          'creditsTotal': a.creditsTotal,
          'daysLeft': a.standing == 'expired' ? 0 : 30,
          'planEndsAt': a.planEndsAt.toUtc().toIso8601String(),
          'planWarning': a.standing == 'expired' ? null : a.planWarning,
          'expiredMessage': a.standing == 'expired'
              ? 'Your plan ended on 31 Jan 2027. Renew to add students and send assessments again.'
              : null,
        },
      });
    }

    if (method == 'GET' && path == '/home/activity') {
      if (activityFails) {
        return _jsonError(500, 'SERVER_ERROR', 'Something went wrong.');
      }
      return _jsonOk({'activity': _activityJson(a.activity)});
    }

    if (method == 'GET' && path == '/profile') {
      return _jsonOk({
        'profile': {
          'id': a.id,
          'name': a.name,
          'ownerName': a.ownerName,
          'phone': a.phone,
          'whatsapp': a.whatsapp,
          'email': a.email,
          'address': a.address,
          'loginEmail': a.email,
        },
        'markitechWhatsapp': markitechWhatsapp,
      });
    }

    if (method == 'POST' && path == '/auth/change-password') {
      final currentPassword = body['currentPassword'] as String? ?? '';
      final newPassword = body['newPassword'] as String? ?? '';
      if (a.password != currentPassword) {
        return _jsonError(400, 'WRONG_PASSWORD', "That isn't your current password.", field: 'currentPassword');
      }
      if (newPassword.length < 10) {
        return _jsonError(400, 'WEAK_PASSWORD', 'Use at least 10 characters.', field: 'newPassword');
      }
      if (newPassword == currentPassword) {
        return _jsonError(400, 'SAME_PASSWORD', 'Choose a password you are not using now.', field: 'newPassword');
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
