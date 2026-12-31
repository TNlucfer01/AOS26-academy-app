// AOS26: who is logged in, for the whole app, from the backend and the phone's
// secure storage.
//
// The token has no expiry time (AD-1); the server ends it after a new
// password or a paused login, and then the app shows the login screen again.

import 'package:flutter/foundation.dart';

import '../../../domain/models/academy.dart';
import '../../../domain/models/academy_profile.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/api/api_session.dart';
import '../../services/external_link_service.dart';
import '../../services/token_storage_service.dart';

enum AuthStatus {
  /// Reading the saved token and asking the server.
  checking,

  /// No token, or it no longer works: show the login screen.
  loggedOut,

  /// Logged in: show the 5 tabs.
  loggedIn,

  /// A token is saved but the server gave no answer we can use: show Try again.
  offline,
}

class AuthRepository extends ChangeNotifier {
  AuthRepository({
    required ApiClient apiClient,
    required TokenStorageService tokenStorage,
    ExternalLinkService? links,
  })  : _api = apiClient,
        _tokens = tokenStorage,
        _session = apiClient.session,
        _links = links ?? UrlLauncherLinkService() {
    _session.addEndedListener(_handleSessionEnded);
  }

  final ApiClient _api;
  final TokenStorageService _tokens;
  final ApiSession _session;
  final ExternalLinkService _links;

  AuthStatus _status = AuthStatus.checking;
  Academy? _academy;

  void _handleSessionEnded() {
    if (_status == AuthStatus.loggedIn) sessionEnded();
  }

  AuthStatus get status => _status;

  /// The academy that is logged in, or null.
  Academy? get academy => _academy;

  /// Reads the saved token and asks the server who it is. Call once when the
  /// app opens, and from Try again.
  Future<void> start() async {
    _set(AuthStatus.checking);
    String? saved;
    try {
      saved = await _tokens.read();
    } on Exception {
      // The phone can't read it: show the login page, not a spinner for ever.
    }
    if (saved == null) return _end();
    _session.setToken(saved);
    switch (await _api.getMe()) {
      case Ok(:final value):
        _academy = value;
        _set(AuthStatus.loggedIn);
      case Failure(:final error):
        if (error is ApiException && error.isLoggedOut) {
          await sessionEnded();
        } else {
          // Keep the token. Only the server ends a login (AD-1): no internet, a
          // failed server or an answer we can't read (a hotel's Wi-Fi page) doesn't.
          _set(AuthStatus.offline);
        }
    }
  }

  /// Fails with an ApiException the login screen shows.
  Future<Result<void>> login({required String email, required String password}) async {
    final result = await _api.login(email: email.trim(), password: password);
    switch (result) {
      case Ok(:final value):
        await _tokens.write(value.token);
        _session.setToken(value.token);
        _academy = value.academy;
        _set(AuthStatus.loggedIn);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Asks the server to email a reset link (#4). Succeeds for any email.
  Future<Result<void>> requestPasswordReset({required String email}) =>
      _api.requestPasswordReset(email: email.trim());

  /// Changes the password (#5). This phone keeps a fresh token; every other
  /// phone is logged out by the server.
  Future<Result<void>> changePassword({required String currentPassword, required String newPassword}) async {
    final asked = _session.token;
    switch (await _api.changePassword(currentPassword: currentPassword, newPassword: newPassword)) {
      case Ok(:final value):
        // Logged out meanwhile, or logged in anew: this token is not for that login.
        if (_session.token != asked) return const Result.ok(null);
        // First for the next calls, then on the phone: the server has ended the
        // old token, so a call that still sent it would log this phone out.
        _session.setToken(value);
        await _tokens.write(value);
        notifyListeners(); // a fresh login: this phone's alerts need it (alerts_repository.dart)
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Forgets the token on this phone.
  Future<Result<void>> logout() async {
    await _forget();
    return const Result.ok(null);
  }

  /// Call when any request answers that the login has ended.
  Future<void> sessionEnded() async {
    try {
      await _forget();
    } on Exception {
      // The phone can't clear the token, but the server refuses it anyway.
      _end();
    }
  }

  /// Fetches the academy's full profile details (#5).
  Future<Result<AcademyProfile>> getProfile() => _api.getProfile();

  /// Why the server ended the last login, or null after a normal Log out.
  String? get endedReason => _session.endedReason;

  /// Opens an external link (such as WhatsApp help) outside the app. False when
  /// nothing on the phone could open it.
  Future<bool> openLink(Uri url) => _links.open(url);

  Future<void> _forget() async {
    await _tokens.clear();
    _end();
  }

  void _end() {
    _session.clear();
    _academy = null;
    _set(AuthStatus.loggedOut);
  }

  void _set(AuthStatus next) {
    _status = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _session.removeEndedListener(_handleSessionEnded);
    super.dispose();
  }
}
