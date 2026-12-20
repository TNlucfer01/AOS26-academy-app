// AOS26: A-02 Forgot password (ticket #4). The server emails a reset link
// that opens the reset page on the website; the answer is the same whether
// or not the email belongs to an academy, so the screen says the same too.

import 'package:flutter/foundation.dart';

import '../../../../data/repositories/auth/auth_repository.dart';
import '../../../../data/services/api/api_exception.dart';
import '../../../../utils/command.dart';
import '../../../core/command_api_error.dart';
import '../../../../utils/result.dart';

class ForgotPasswordViewModel extends ChangeNotifier {
  ForgotPasswordViewModel({required AuthRepository authRepository, this.email = ''})
      : _auth = authRepository {
    send = Command1<void, String>(_send);
  }

  final AuthRepository _auth;

  /// The email typed on the login screen, to start with.
  final String email;

  late final Command1<void, String> send;

  ApiException? get error => send.apiError;

  Future<Result<void>> _send(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'email', message: 'Enter your email.'));
    }
    return _auth.requestPasswordReset(email: trimmed);
  }

  @override
  void dispose() {
    send.dispose();
    super.dispose();
  }
}
