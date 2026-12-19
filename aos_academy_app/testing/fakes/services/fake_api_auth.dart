// AOS26: auth, session, home, and profile handlers for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeAuth on _FakeApiBase {
  @override
  Future<Result<LoginResponse>> login({required String email, required String password}) async {
    loginCalls += 1;
    if (offline) return const Result.failure(ApiException.offline());
    final a = _byEmail(email);
    if (a != null && a.locked) {
      return const Result.failure(ApiException(
        status: 423,
        code: ApiErrorCodes.locked,
        message: 'Too many tries. Try again in 15 minutes.',
        details: {'retryAfterSeconds': 840},
      ));
    }
    if (a == null || a.password != password) {
      if (a != null && ++a.wrongTries >= 5) {
        a.locked = true;
        return const Result.failure(ApiException(
          status: 423,
          code: ApiErrorCodes.locked,
          message: 'Too many tries. Try again in 15 minutes.',
          details: {'retryAfterSeconds': 900},
        ));
      }
      return const Result.failure(
        ApiException(status: 401, code: ApiErrorCodes.wrongLogin, message: 'Wrong email or password.'),
      );
    }
    if (!a.paidYet) {
      return const Result.failure(ApiException(
        status: 403,
        code: ApiErrorCodes.notPaid,
        message: "This academy hasn't paid for its first plan yet. Please contact Markitech.",
      ));
    }
    if (a.pausedReason != null) {
      return Result.failure(ApiException(
        status: 403,
        code: ApiErrorCodes.paused,
        message: 'Markitech has paused this login.',
        details: {'reason': a.pausedReason, 'markitechWhatsapp': markitechWhatsapp},
      ));
    }
    a.wrongTries = 0;
    final token = 'token-${a.id}-${_tokens.length}';
    _tokens[token] = a.id;
    return Result.ok(LoginResponse(token: token, academy: a.toAcademy()));
  }

  /// Emails a reset link was asked for, whether or not they exist.
  final List<String> resetRequests = [];

  @override
  Future<Result<void>> requestPasswordReset({required String email}) async {
    if (offline) return const Result.failure(ApiException.offline());
    resetRequests.add(email);
    return const Result.ok(null);
  }

  /// Like the academy using the emailed link: a new password, and every
  /// older token stops working.
  void resetPasswordByLink(int academyId, String newPassword) {
    academies.firstWhere((a) => a.id == academyId).password = newPassword;
    _tokens.forEach((token, id) {
      if (id == academyId) ended.add(token);
    });
  }

  int homeCalls = 0;

  @override
  Future<Result<HomeSummary>> getHome() async {
    homeCalls += 1;
    return switch (signedIn()) {
      Ok(:final value) => Result.ok(HomeSummary(
          academyName: value.name,
          standing: value.standing,
          studentsUsed: value.studentsUsed,
          studentLimit: value.studentLimit,
          creditsLeft: value.creditsLeft,
          creditsTotal: value.creditsTotal,
          daysLeft: value.standing == 'expired' ? 0 : 30,
          planEndsAt: value.planEndsAt,
          planWarning: value.standing == 'expired' ? null : value.planWarning,
          expiredMessage: value.standing == 'expired'
              ? 'Your plan ended on 31 Jan 2027. Renew to add students and send assessments again.'
              : null,
        )),
      Failure(:final error) => Result.failure(error),
    };
  }

  /// Set to make only the Home activity call fail (the tiles still load).
  bool activityFails = false;

  @override
  Future<Result<HomeActivity>> getHomeActivity() async {
    if (activityFails) {
      return const Result.failure(ApiException(status: 500, code: 'SERVER_ERROR', message: 'Something went wrong.'));
    }
    return switch (signedIn()) {
      Ok(:final value) => Result.ok(value.activity),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  Future<Result<AcademyProfile>> getProfile() async => switch (signedIn()) {
        Ok(:final value) => Result.ok(AcademyProfile(
            id: value.id,
            name: value.name,
            ownerName: value.ownerName,
            phone: value.phone,
            whatsapp: value.whatsapp,
            email: value.email,
            address: value.address,
            loginEmail: value.email,
            markitechWhatsapp: markitechWhatsapp,
          )),
        Failure(:final error) => Result.failure(error),
      };

  @override
  Future<Result<String>> changePassword({required String currentPassword, required String newPassword}) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    if (a.password != currentPassword) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'WRONG_PASSWORD',
        message: "That isn't your current password.",
        field: 'currentPassword',
      ));
    }
    if (newPassword.length < 10) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'WEAK_PASSWORD',
        message: 'Use at least 10 characters.',
        field: 'newPassword',
      ));
    }
    if (newPassword == currentPassword) {
      return const Result.failure(ApiException(
        status: 400,
        code: 'SAME_PASSWORD',
        message: 'Choose a password you are not using now.',
        field: 'newPassword',
      ));
    }
    resetPasswordByLink(a.id, newPassword); // every older token ends
    final token = 'token-${a.id}-${_tokens.length}';
    _tokens[token] = a.id;
    return Result.ok(token);
  }

  /// A token for [academyId] as if another phone logged in, for tests.
  String loginOnAnotherPhone(int academyId) {
    final token = 'token-$academyId-${_tokens.length}';
    _tokens[token] = academyId;
    return token;
  }

  /// True while [token] still opens the academy's data.
  bool isTokenActive(String token) => _tokens.containsKey(token) && !ended.contains(token);

  @override
  Future<Result<Academy>> getMe() async => switch (signedIn()) {
        Ok(:final value) => Result.ok(value.toAcademy()),
        Failure(:final error) => Result.failure(error),
      };

  /// Like the owner sending a new login: every token so far stops working.
  void endAllSessions() => ended.addAll(_tokens.keys);
}
