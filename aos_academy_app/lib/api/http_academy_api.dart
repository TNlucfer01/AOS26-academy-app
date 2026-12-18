// AOS26: the real AcademyApi, over HTTP to the shared backend.
//
// The base address comes from the build:
//   flutter run --dart-define=AOS26_API_URL=http://10.0.2.2:4000
// (10.0.2.2 is the PC itself, seen from the Android emulator.)

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'academy_api.dart';

class HttpAcademyApi implements AcademyApi {
  HttpAcademyApi({required this.baseUrl, http.Client? client}) : _client = client ?? http.Client();

  static const defaultBaseUrl = String.fromEnvironment(
    'AOS26_API_URL',
    defaultValue: 'https://aos26-api.onrender.com',
  );

  final String baseUrl;
  final http.Client _client;

  // The free Render server can take a while to wake up.
  static const _timeout = Duration(seconds: 60);

  Uri _uri(String path) => Uri.parse('$baseUrl/api/academy$path');

  Map<String, String> _headers([String? token]) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  @override
  Future<LoginResult> login({required String email, required String password}) async {
    final body = await _send(
      () => _client.post(
        _uri('/auth/login'),
        headers: _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      ),
    );
    return LoginResult(
      token: body['token'] as String,
      academy: Academy.fromJson(body['academy'] as Map<String, dynamic>),
    );
  }

  @override
  Future<Academy> me(String token) async {
    final body = await _send(() => _client.get(_uri('/auth/me'), headers: _headers(token)));
    return Academy.fromJson(body['academy'] as Map<String, dynamic>);
  }

  /// Sends a request and returns the JSON body, or throws [ApiException].
  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    final http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on SocketException {
      throw _offline();
    } on TimeoutException {
      throw _offline();
    } on http.ClientException {
      throw _offline();
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } on FormatException {
      body = const {};
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return body;

    final error = (body['error'] as Map<String, dynamic>?) ?? const {};
    final details = Map<String, dynamic>.of(error)..removeWhere((k, _) => const {'code', 'message', 'field'}.contains(k));
    throw ApiException(
      status: res.statusCode,
      code: error['code'] as String? ?? 'SERVER_ERROR',
      message: error['message'] as String? ?? 'Something went wrong. Please try again.',
      field: error['field'] as String?,
      details: details,
    );
  }

  ApiException _offline() => const ApiException(
        status: 0,
        code: ApiException.offlineCode,
        message: "Can't reach Abacus Online. Check your internet and try again.",
      );
}
