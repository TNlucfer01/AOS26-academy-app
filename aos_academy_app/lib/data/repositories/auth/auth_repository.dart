// AOS26: who is logged in, for the whole app.
//
// The token has no expiry time (AD-1); the server ends it after a new
// password or a paused login, and then the app shows the login screen again.

import 'package:flutter/foundation.dart';

import '../../../domain/models/academy.dart';
import '../../../domain/models/academy_profile.dart';
import '../../../utils/result.dart';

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

abstract class AuthRepository extends ChangeNotifier {
  AuthStatus get status;

  /// The academy that is logged in, or null.
  Academy? get academy;

  /// Reads the saved token and asks the server who it is. Call once when the
  /// app opens, and from Try again.
  Future<void> start();

  /// Fails with an ApiException the login screen shows.
  Future<Result<void>> login({required String email, required String password});

  /// Asks the server to email a reset link (#4). Succeeds for any email.
  Future<Result<void>> requestPasswordReset({required String email});

  /// Changes the password (#5). This phone keeps a fresh token; every other
  /// phone is logged out by the server.
  Future<Result<void>> changePassword({required String currentPassword, required String newPassword});

  /// Forgets the token on this phone.
  Future<Result<void>> logout();

  /// Call when any request answers that the login has ended.
  Future<void> sessionEnded();

  /// Fetches the academy's full profile details (#5).
  Future<Result<AcademyProfile>> getProfile();

  /// Opens an external link (such as WhatsApp help) outside the app.
  Future<void> openLink(Uri url);
}
