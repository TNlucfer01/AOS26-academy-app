// AOS26: the app shell after login (AD-2): which tab is open, and the
// expired banner every tab shows (#6).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_repository.dart';
import '../../../data/repositories/home/home_repository.dart';

class ShellViewModel extends ChangeNotifier {
  ShellViewModel({required AuthRepository authRepository, required HomeRepository homeRepository})
      : _auth = authRepository,
        _home = homeRepository {
    _home.addListener(notifyListeners);
  }

  final AuthRepository _auth;
  final HomeRepository _home;

  int _tabIndex = 0;
  int get tabIndex => _tabIndex;

  bool get onHome => _tabIndex == 0;

  String get academyName => _auth.academy?.name ?? 'Home';

  /// The academy's logo for the Home header, or null to show the name alone.
  Uint8List? get logo => _home.logo;

  /// The server's expired words, or null while the plan runs. Before Home has
  /// loaded, the login's own standing says whether it has ended.
  String? get expiredMessage {
    final summary = _home.summary;
    if (summary != null) return summary.isExpired ? summary.expiredMessage ?? 'Your plan has ended.' : null;
    return (_auth.academy?.isExpired ?? false) ? 'Your plan has ended. Renew to keep working.' : null;
  }

  bool get planEnded => expiredMessage != null;

  void selectTab(int index) {
    if (index == _tabIndex) return;
    _tabIndex = index;
    notifyListeners();
  }

  @override
  void dispose() {
    _home.removeListener(notifyListeners);
    super.dispose();
  }
}
