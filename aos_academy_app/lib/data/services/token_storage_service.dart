// AOS26: where the login token is kept on the phone, until Log out (AD-1).

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class TokenStorageService {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

/// The real store: the phone's secure storage (Android Keystore, iOS Keychain).
class SecureTokenStorageService implements TokenStorageService {
  // If Android can no longer read it, start empty: the academy logs in again
  // instead of being stuck.
  SecureTokenStorageService([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage(aOptions: AndroidOptions(resetOnError: true));

  static const _key = 'aos26_academy_token';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
