// AOS26: who is logged in, for the whole app.
//
// On start it reads the saved token and asks the server who it is. The token
// has no expiry time (AD-1); the server ends it after a new password or a
// paused login, and then the app shows the login screen again.

import 'package:material_ui/material_ui.dart';

import '../api/academy_api.dart';
import 'token_store.dart';

enum AuthStatus {
  /// Reading the saved token and asking the server.
  checking,

  /// No token, or it no longer works: show the login screen.
  loggedOut,

  /// Logged in: show the 5 tabs.
  loggedIn,

  /// A token is saved but the server can't be reached: show Try again.
  offline,
}

class AuthController extends ChangeNotifier {
  AuthController({required this.api, required this.tokens});

  final AcademyApi api;
  final TokenStore tokens;

  AuthStatus status = AuthStatus.checking;
  Academy? academy;
  String? token;

  /// Call once when the app opens (and from Try again).
  Future<void> start() async {
    _set(AuthStatus.checking);
    final saved = await tokens.read();
    if (saved == null) return _loggedOut();
    try {
      academy = await api.me(saved);
      token = saved;
      _set(AuthStatus.loggedIn);
    } on ApiException catch (e) {
      if (e.code == ApiException.offlineCode || e.status >= 500) {
        // Keep the token: the academy is still logged in, the server is just away.
        _set(AuthStatus.offline);
      } else {
        await _loggedOut();
      }
    }
  }

  /// Throws [ApiException] for the login screen to show.
  Future<void> logIn({required String email, required String password}) async {
    final result = await api.login(email: email.trim(), password: password);
    await tokens.write(result.token);
    token = result.token;
    academy = result.academy;
    _set(AuthStatus.loggedIn);
  }

  Future<void> logOut() => _loggedOut();

  Future<void> _loggedOut() async {
    await tokens.clear();
    token = null;
    academy = null;
    _set(AuthStatus.loggedOut);
  }

  void _set(AuthStatus next) {
    status = next;
    notifyListeners();
  }
}
