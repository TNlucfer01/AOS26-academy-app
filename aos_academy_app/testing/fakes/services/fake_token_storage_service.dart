// AOS26: a TokenStorageService in memory, standing in for secure storage.

import 'package:aos_academy_app/data/services/token_storage_service.dart';

class FakeTokenStorageService implements TokenStorageService {
  FakeTokenStorageService([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String value) async => token = value;

  @override
  Future<void> clear() async => token = null;
}
