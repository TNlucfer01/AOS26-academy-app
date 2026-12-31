// AOS26: holds the active auth token and notifies listeners when the server
// rejects it. Passed into both ApiClient and AuthRepository so neither mutates
// callback fields on the other after construction.

import 'package:flutter/foundation.dart';

class ApiSession {
  ApiSession({this._token});

  String? _token;
  final List<VoidCallback> _endedListeners = [];

  /// Why the server ended the last login, in its words; null after Log out and
  /// once somebody has logged in.
  String? get endedReason => _endedReason;
  String? _endedReason;

  /// Current bearer token, or null when logged out.
  String? get token => _token;

  /// True while a bearer token is set for outgoing requests.
  bool get hasToken => _token != null;

  void setToken(String? token) {
    _token = token;
    if (token != null) _endedReason = null;
  }

  void clear() {
    _token = null;
  }

  void addEndedListener(VoidCallback listener) {
    _endedListeners.add(listener);
  }

  void removeEndedListener(VoidCallback listener) {
    _endedListeners.remove(listener);
  }

  /// Signals that the backend rejected the active token as ended/expired.
  void notifyEnded([String? reason]) {
    _endedReason = reason;
    for (final listener in List<VoidCallback>.of(_endedListeners)) {
      listener();
    }
  }
}
