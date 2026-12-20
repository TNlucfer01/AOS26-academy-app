// AOS26: Change password, from Profile (ticket #5). Needs the current
// password; the server logs out every other phone and this one stays in.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';
import '../../../utils/result.dart';

typedef PasswordChange = ({String current, String next, String repeat});

class ChangePasswordViewModel extends ChangeNotifier {
  ChangePasswordViewModel({required AuthRepository authRepository}) : _auth = authRepository {
    save = Command1<void, PasswordChange>(_save);
  }

  final AuthRepository _auth;

  late final Command1<void, PasswordChange> save;

  ApiException? get error => save.apiError;

  /// The message for one field ('currentPassword', 'newPassword', 'repeat').
  String? fieldError(String field) => save.fieldError(field);

  Future<Result<void>> _save(PasswordChange c) async {
    if (c.current.isEmpty) {
      return const Result.failure(
        ApiException.invalid(field: 'currentPassword', message: 'Enter your current password.'),
      );
    }
    if (c.next != c.repeat) {
      return const Result.failure(ApiException.invalid(field: 'repeat', message: "The two passwords don't match."));
    }
    // Length and "not the same as now" are checked by the server, in its words.
    return _auth.changePassword(currentPassword: c.current, newPassword: c.next);
  }

  @override
  void dispose() {
    save.dispose();
    super.dispose();
  }
}
