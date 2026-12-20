// AOS26: shared search-query state for view models that filter in the app.

import 'package:flutter/foundation.dart';

mixin SearchQuery on ChangeNotifier {
  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void search(String text) {
    if (text == _searchQuery) return;
    _searchQuery = text;
    notifyListeners();
  }
}
