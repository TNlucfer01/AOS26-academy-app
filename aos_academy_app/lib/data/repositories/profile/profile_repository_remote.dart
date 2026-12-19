// AOS26: Profile from the backend. Not cached: Profile is opened rarely and
// should show what Markitech has saved now.

import '../../../domain/models/academy_profile.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import 'profile_repository.dart';

class ProfileRepositoryRemote implements ProfileRepository {
  ProfileRepositoryRemote({required ApiClient apiClient}) : _api = apiClient;

  final ApiClient _api;

  @override
  Future<Result<AcademyProfile>> getProfile() => _api.getProfile();
}
