// AOS26: Home's summary and activity from the backend, kept fresh when
// students, assessments, or competitions change, and forgotten on Log out so
// another academy never sees the last one's tiles.

import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../assessments/assessments_repository.dart';
import '../auth/auth_repository.dart';
import '../competitions/competitions_repository.dart';
import '../students/students_repository.dart';
import 'home_repository.dart';

class HomeRepositoryRemote extends HomeRepository {
  HomeRepositoryRemote({
    required ApiClient apiClient,
    required AuthRepository authRepository,
    required StudentsRepository studentsRepository,
    required AssessmentsRepository assessmentsRepository,
    required CompetitionsRepository competitionsRepository,
  })  : _api = apiClient,
        _auth = authRepository,
        _students = studentsRepository,
        _assessments = assessmentsRepository,
        _competitions = competitionsRepository {
    _auth.addListener(_onAuthChanged);
    _students.addListener(_onPeerChanged);
    _assessments.addListener(_onPeerChanged);
    _competitions.addListener(_onPeerChanged);
  }

  final ApiClient _api;
  final AuthRepository _auth;
  final StudentsRepository _students;
  final AssessmentsRepository _assessments;
  final CompetitionsRepository _competitions;

  HomeSummary? _summary;
  HomeActivity? _activity;

  @override
  HomeSummary? get summary => _summary;

  @override
  HomeActivity? get activity => _activity;

  @override
  Future<Result<HomeSummary>> refresh() async {
    final results = await (_api.getHome(), _api.getHomeActivity()).wait;
    var changed = false;
    if (results.$1 case Ok(:final value)) {
      _summary = value;
      changed = true;
    }
    if (results.$2 case Ok(:final value)) {
      _activity = value;
      changed = true;
    }
    if (changed) notifyListeners();
    return results.$1;
  }

  @override
  Future<Result<HomeActivity>> getActivity() async {
    final result = await _api.getHomeActivity();
    if (result case Ok(:final value)) {
      _activity = value;
      notifyListeners();
    }
    return result;
  }

  void _onPeerChanged() {
    if (_auth.status == AuthStatus.loggedIn) refresh();
  }

  void _onAuthChanged() {
    if (_auth.status != AuthStatus.loggedIn && (_summary != null || _activity != null)) {
      _summary = null;
      _activity = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _students.removeListener(_onPeerChanged);
    _assessments.removeListener(_onPeerChanged);
    _competitions.removeListener(_onPeerChanged);
    super.dispose();
  }
}
