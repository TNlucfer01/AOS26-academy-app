// AOS26: A-05 Home: tiles for students used out of the limit, credits left
// and the plan end date, and the plan warning (#6); then Needs you, the last
// test, the top student per level and recent assessments (#7).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/home/home_repository.dart';
import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({required HomeRepository homeRepository}) : _home = homeRepository {
    _home.addListener(notifyListeners);
    // HomeRepository already listens to sibling repositories and refreshes.
    load = ScreenLoader<HomeSummary>(_home.refresh);
  }

  final HomeRepository _home;

  late final ScreenLoader<HomeSummary> load;

  HomeSummary? get summary => _home.summary;

  /// Null until loaded; Home still shows the tiles if only this part fails.
  HomeActivity? get activity => _home.activity;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    _home.removeListener(notifyListeners);
    super.dispose();
  }
}
