// AOS26: A-01 Login (AD-1, AD-4). The server decides every answer; the view
// model only checks for empty fields first and keeps the last answer.

import 'package:flutter/foundation.dart';

import '../../../../config/environment.dart';
import '../../../../data/repositories/auth/auth_repository.dart';
import '../../../../data/services/api/api_exception.dart';
import '../../../../utils/command.dart';
import '../../../core/command_api_error.dart';
import '../../../../utils/result.dart';
import '../../../../utils/text.dart';
import '../../../../utils/whatsapp.dart';

typedef Credentials = ({String email, String password});

class LoginViewModel extends ChangeNotifier {
  LoginViewModel({required AuthRepository authRepository})
      : _auth = authRepository,
        _endedReason = authRepository.endedReason {
    login = Command1<void, Credentials>(_login);
  }

  final AuthRepository _auth;

  /// Why the server ended the last login; gone once they try again.
  String? _endedReason;

  late final Command1<void, Credentials> login;

  /// The last refusal, in the server's format, or null.
  ApiException? get error => login.apiError;

  Map<String, String> _missing = {};

  String? fieldError(String field) => _missing[field] ?? login.fieldError(field);

  /// Marks every empty box at once; only a filled form goes to the server.
  void submit(Credentials c) {
    _missing = {
      if (c.email.trim().isEmpty) 'email': 'Enter your email.',
      if (c.password.isEmpty) 'password': 'Enter your password.',
    };
    if (_missing.isEmpty) {
      login.execute(c);
    } else {
      _endedReason = null;
      login.clearResult(); // the last answer is not about this try
    }
  }

  bool get hasGeneralError => error == null ? _endedReason != null : error!.field == null;

  bool get isPaused => error?.code == ApiErrorCodes.paused;

  String? get pausedReason => error?.details['reason'] as String?;

  String? get problemText {
    final e = error;
    if (e == null) return _endedReason;
    if (e.code == ApiErrorCodes.locked) {
      final seconds = (e.details['retryAfterSeconds'] as num?)?.toInt() ?? 15 * 60;
      final minutes = (seconds / 60).ceil();
      return 'Too many tries. Try again in ${plural(minutes, 'minute')}.';
    }
    return e.message;
  }

  Future<Result<void>> _login(Credentials c) {
    _endedReason = null;
    return _auth.login(email: c.email.trim(), password: c.password);
  }

  /// The WhatsApp Markitech link for a paused login, or null.
  Uri? get pausedWhatsappLink => whatsappLink(error?.details['markitechWhatsapp'] as String?);

  /// False when it didn't open.
  Future<bool> openWhatsapp() => _open(pausedWhatsappLink);

  Future<bool> _open(Uri? link) async => link != null && await _auth.openLink(link);

  /// Markitech support WhatsApp link for general login help, when configured.
  Uri? get helpWhatsappLink => whatsappLink(Environment.markitechWhatsapp);

  Future<bool> openHelpWhatsapp() => _open(helpWhatsappLink);

  @override
  void dispose() {
    login.dispose();
    super.dispose();
  }
}
