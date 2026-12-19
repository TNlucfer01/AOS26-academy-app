// AOS26: the app shell after login (AD-2): which tab is open.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_repository.dart';

class ShellViewModel extends ChangeNotifier {
  ShellViewModel({required AuthRepository authRepository}) : _auth = authRepository;

  final AuthRepository _auth;

  int _tabIndex = 0;
  int get tabIndex => _tabIndex;

  bool get onHome => _tabIndex == 0;

  String get academyName => _auth.academy?.name ?? 'Home';

  void selectTab(int index) {
    if (index == _tabIndex) return;
    _tabIndex = index;
    notifyListeners();
  }
}
