// AOS26: the auth repository keeps the login on the phone until Log out, and
// keeps it when the server is only away.

import 'dart:async';

import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/fake_token_storage_service.dart';

void main() {
  late FakeApiClient api;
  late FakeTokenStorageService tokens;

  AuthRepository newRepository() => AuthRepository(apiClient: api, tokenStorage: tokens);

  setUp(() {
    api = FakeApiClient();
    tokens = FakeTokenStorageService();
  });

  test('no saved token: logged out', () async {
    final auth = newRepository();
    await auth.start();
    expect(auth.status, AuthStatus.loggedOut);
  });

  test("a phone that can't read its storage shows the login page, not a spinner", () async {
    tokens.broken = true;
    final auth = newRepository();
    await auth.start();
    expect(auth.status, AuthStatus.loggedOut);
  });

  test("an ended session logs out even when the phone can't clear the token", () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    tokens.broken = true;
    await auth.sessionEnded();
    expect(auth.status, AuthStatus.loggedOut);
    expect(api.session.token, isNull);
  });

  test('login keeps the token; a new start finds it again', () async {
    final first = newRepository();
    await first.start();
    expect(await first.login(email: 'sri@abacus.test', password: 'right password'), isA<Ok<void>>());
    expect(first.status, AuthStatus.loggedIn);
    expect(tokens.token, isNotNull);

    final again = newRepository();
    await again.start();
    expect(again.status, AuthStatus.loggedIn);
    expect(again.academy?.name, 'Sri Abacus');
  });

  test('a refused login is returned, not thrown', () async {
    final auth = newRepository();
    await auth.start();
    expect(await auth.login(email: 'sri@abacus.test', password: 'no'), isA<Failure<void>>());
    expect(auth.status, AuthStatus.loggedOut);
  });

  test('server away: offline and the token is kept', () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    api.offline = true;
    final again = newRepository();
    await again.start();
    expect(again.status, AuthStatus.offline);
    expect(tokens.token, isNotNull);
  });

  test('only the server ends a login: any other answer keeps it, with Try again', () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    Future<AuthStatus> opened() async {
      final again = newRepository();
      await again.start();
      return again.status;
    }

    // A page of the hotel's Wi-Fi in place of our server's answer.
    api.hostedFiles['/api/academy/auth/me'] = '<html>Log in to the Wi-Fi</html>'.codeUnits;
    expect(await opened(), AuthStatus.offline);
    api.hostedFiles.clear();
    api.refuse('GET /auth/me', status: 404, code: 'SERVER_ERROR', message: 'Not here.');
    expect(await opened(), AuthStatus.offline);
    expect(tokens.token, isNotNull);

    api.allow('GET /auth/me');
    expect(await opened(), AuthStatus.loggedIn);
    api.ended.add(tokens.token!);
    expect(await opened(), AuthStatus.loggedOut);
    expect(tokens.token, isNull);
  });

  test('a new password keeps this phone logged in while it stores the new token', () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    final old = tokens.token!;
    final stored = Completer<void>();
    tokens.slow = stored.future;
    final change = auth.changePassword(currentPassword: 'right password', newPassword: 'another password 1');
    for (var i = 0; i < 5; i += 1) {
      await Future<void>.delayed(Duration.zero);
    }

    api.ended.add(old); // the server ends every login from before
    await api.getHome(); // a screen loads meanwhile
    stored.complete();
    expect(await change, isA<Ok<void>>());
    expect(auth.status, AuthStatus.loggedIn);
    expect(tokens.token, isNot(old));
  });

  test('Log out while a new password is on its way: the late answer does not log in again', () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    final gate = api.hold('POST /auth/change-password');
    final change = auth.changePassword(currentPassword: 'right password', newPassword: 'another password 1');
    await Future<void>.delayed(Duration.zero);
    await auth.logout();
    gate.complete();
    await change;
    expect(auth.status, AuthStatus.loggedOut);
    expect(api.session.token, isNull);
    expect(tokens.token, isNull);
  });

  test('an ended session forgets the token', () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    await auth.sessionEnded();
    expect(auth.status, AuthStatus.loggedOut);
    expect(tokens.token, isNull);
  });

  test('api.session.notifyEnded logs out an active session and detaches on dispose', () async {
    final auth = newRepository();
    await auth.login(email: 'sri@abacus.test', password: 'right password');
    expect(auth.status, AuthStatus.loggedIn);

    api.session.notifyEnded();
    await Future<void>.delayed(Duration.zero);
    expect(auth.status, AuthStatus.loggedOut);
    expect(tokens.token, isNull);

    await auth.login(email: 'sri@abacus.test', password: 'right password');
    auth.dispose();
    api.session.notifyEnded();
    await Future<void>.delayed(Duration.zero);
    expect(auth.status, AuthStatus.loggedIn);
  });
}
