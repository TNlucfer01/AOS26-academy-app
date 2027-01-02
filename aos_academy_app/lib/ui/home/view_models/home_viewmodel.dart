// AOS26: A-05 Home: tiles for students used out of the limit, credits left
// and the plan end date, and the plan warning (#6); then Needs you, the last
// test, the top student per level and recent assessments (#7). Tests that end
// today have Remind, and students to check on are listed (AD-36).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/repositories/home/home_repository.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../domain/models/home_today.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/student_approval.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required HomeRepository homeRepository,
    required AssessmentsRepository assessmentsRepository,
    required StudentsRepository studentsRepository,
  }) : _home = homeRepository {
    approval = StudentApproval(students: studentsRepository);
    remind = Command1<int, int>(assessmentsRepository.remind);
    _home.addListener(notifyListeners);
    // HomeRepository already listens to sibling repositories and refreshes.
    load = ScreenLoader<HomeSummary>(_home.refresh);
  }

  final HomeRepository _home;

  late final ScreenLoader<HomeSummary> load;

  /// Reminds the parents of students who haven't taken a test that ends today.
  late final Command1<int, int> remind;

  /// Approve on a student in Needs you (AD-40), without leaving Home.
  late final StudentApproval approval;

  HomeSummary? get summary => _home.summary;

  /// Null until loaded; Home still shows the tiles if only this part fails.
  HomeActivity? get activity => _home.activity;

  /// Null until loaded, and with an older server.
  HomeToday? get today => _home.today;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    approval.dispose();
    _home.removeListener(notifyListeners);
    super.dispose();
  }
}
