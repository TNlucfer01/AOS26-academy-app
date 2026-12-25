// AOS26: a TokenStorageService in memory, standing in for secure storage.

import 'package:aos_academy_app/data/services/token_storage_service.dart';

class FakeTokenStorageService implements TokenStorageService {
  FakeTokenStorageService([this.token]);

  String? token;

  /// Set to play a phone whose storage fails.
  bool broken = false;

  void _check() {
    if (broken) throw Exception('storage failed');
  }

  @override
  Future<String?> read() async {
    _check();
    return token;
  }

  @override
  Future<void> write(String value) async {
    _check();
    token = value;
  }

  @override
  Future<void> clear() async {
    _check();
    token = null;
  }
}
