// AOS26: Home's summary from the backend, forgotten on Log out so another
// academy never sees the last one's tiles.

import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../auth/auth_repository.dart';
import 'home_repository.dart';

class HomeRepositoryRemote extends HomeRepository {
  HomeRepositoryRemote({required ApiClient apiClient, required AuthRepository authRepository})
      : _api = apiClient,
        _auth = authRepository {
    _auth.addListener(_onAuthChanged);
  }

  final ApiClient _api;
  final AuthRepository _auth;

  HomeSummary? _summary;

  @override
  HomeSummary? get summary => _summary;

  @override
  Future<Result<HomeSummary>> refresh() async {
    final result = await _api.getHome();
    if (result case Ok(:final value)) {
      _summary = value;
      notifyListeners();
    }
    return result;
  }

  @override
  Future<Result<HomeActivity>> getActivity() => _api.getHomeActivity();

  void _onAuthChanged() {
    if (_auth.status != AuthStatus.loggedIn && _summary != null) {
      _summary = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
