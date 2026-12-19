// AOS26: the answer to POST /api/academy/auth/login.

import '../../../../domain/models/academy.dart';

class LoginResponse {
  const LoginResponse({required this.token, required this.academy});

  /// Kept on the phone until Log out; it has no expiry time (AD-1).
  final String token;
  final Academy academy;

  factory LoginResponse.fromJson(Map<String, dynamic> json) => LoginResponse(
        token: json['token'] as String,
        academy: Academy.fromJson(json['academy'] as Map<String, dynamic>),
      );
}
