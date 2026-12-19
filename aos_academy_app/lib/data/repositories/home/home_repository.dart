// AOS26: Home's tiles and the plan standing (#6). Kept here, not in one view
// model, because the expired banner shows on every tab.

import 'package:flutter/foundation.dart';

import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../utils/result.dart';

abstract class HomeRepository extends ChangeNotifier {
  /// The last summary from the server, or null before the first load.
  HomeSummary? get summary;

  /// The last activity from the server, or null before the first load.
  HomeActivity? get activity;

  /// Asks the server again for both summary and activity.
  Future<Result<HomeSummary>> refresh();

  /// Needs you, last test, top students and recent assessments (#7).
  Future<Result<HomeActivity>> getActivity();
}
