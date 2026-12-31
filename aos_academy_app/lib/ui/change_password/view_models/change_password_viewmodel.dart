// AOS26: Change password, from Profile (ticket #5). Needs the current
// password; the server logs out every other phone and this one stays in.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_repository.dart';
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

  /// What went wrong beside the boxes, in words, or null.
  String? get problem => save.refusalBeside(const {'currentPassword', 'newPassword'}.contains)?.message;

  Map<String, String> _local = {};

  /// The message for one field ('currentPassword', 'newPassword', 'repeat').
  String? fieldError(String field) => _local[field] ?? save.fieldError(field);

  /// Shows every local problem at once; only a clean form goes to the server.
  void submit(PasswordChange c) {
    _local = {
      if (c.current.isEmpty) 'currentPassword': 'Enter your current password.',
      if (c.next.isEmpty) 'newPassword': 'Enter a new password.',
      if (c.next != c.repeat) 'repeat': "The two passwords don't match.",
    };
    notifyListeners();
    if (_local.isEmpty) save.execute(c);
  }

  // Length and "not the same as now" are checked by the server, in its words.
  Future<Result<void>> _save(PasswordChange c) =>
      _auth.changePassword(currentPassword: c.current, newPassword: c.next);

  @override
  void dispose() {
    save.dispose();
    super.dispose();
  }
}
