// AOS26: the academy's own details for Profile (#5).

import '../../../domain/models/academy_profile.dart';
import '../../../utils/result.dart';

abstract class ProfileRepository {
  Future<Result<AcademyProfile>> getProfile();
}
