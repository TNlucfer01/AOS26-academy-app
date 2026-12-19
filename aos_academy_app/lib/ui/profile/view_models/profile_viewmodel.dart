// AOS26: A-04 Profile, first piece: who is logged in and Log out. Academy
// details, change password and help come with ticket #5.

import '../../../data/repositories/auth/auth_repository.dart';
import '../../../domain/models/academy.dart';
import '../../../utils/command.dart';

class ProfileViewModel {
  ProfileViewModel({required AuthRepository authRepository}) : _auth = authRepository {
    logout = Command0<void>(_auth.logout);
  }

  final AuthRepository _auth;

  Academy? get academy => _auth.academy;

  late final Command0<void> logout;
}
