// AOS26: the AuthRepository backed by the API client and the phone's secure
// storage.

import '../../../domain/models/academy.dart';
import '../../../domain/models/academy_profile.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/api/api_session.dart';
import '../../services/external_link_service.dart';
import '../../services/token_storage_service.dart';
import 'auth_repository.dart';

class AuthRepositoryRemote extends AuthRepository {
  AuthRepositoryRemote({
    required ApiClient apiClient,
    required TokenStorageService tokenStorage,
    ExternalLinkService? links,
  })  : _api = apiClient,
        _tokens = tokenStorage,
        _session = apiClient.session,
        _links = links ?? UrlLauncherLinkService() {
    _session.addEndedListener(_handleSessionEnded);
  }

  final ApiClient _api;
  final TokenStorageService _tokens;
  final ApiSession _session;
  final ExternalLinkService _links;

  AuthStatus _status = AuthStatus.checking;
  Academy? _academy;

  void _handleSessionEnded() {
    if (_status == AuthStatus.loggedIn) sessionEnded();
  }

  @override
  AuthStatus get status => _status;

  @override
  Academy? get academy => _academy;

  @override
  Future<void> start() async {
    _set(AuthStatus.checking);
    final saved = await _tokens.read();
    if (saved == null) return _forget();
    _session.setToken(saved);
    switch (await _api.getMe()) {
      case Ok(:final value):
        _academy = value;
        _set(AuthStatus.loggedIn);
      case Failure(:final error):
        if (error is ApiException && error.isServerAway) {
          // Keep the token: the academy is still logged in, the server is just away.
          _set(AuthStatus.offline);
        } else {
          await _forget();
        }
    }
  }

  @override
  Future<Result<void>> login({required String email, required String password}) async {
    final result = await _api.login(email: email.trim(), password: password);
    switch (result) {
      case Ok(:final value):
        await _tokens.write(value.token);
        _session.setToken(value.token);
        _academy = value.academy;
        _set(AuthStatus.loggedIn);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> requestPasswordReset({required String email}) =>
      _api.requestPasswordReset(email: email.trim());

  @override
  Future<Result<void>> changePassword({required String currentPassword, required String newPassword}) async {
    switch (await _api.changePassword(currentPassword: currentPassword, newPassword: newPassword)) {
      case Ok(:final value):
        await _tokens.write(value);
        _session.setToken(value);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> logout() async {
    await _forget();
    return const Result.ok(null);
  }

  @override
  Future<void> sessionEnded() => _forget();

  @override
  Future<Result<AcademyProfile>> getProfile() => _api.getProfile();

  @override
  Future<void> openLink(Uri url) => _links.open(url);

  Future<void> _forget() async {
    await _tokens.clear();
    _session.clear();
    _academy = null;
    _set(AuthStatus.loggedOut);
  }

  void _set(AuthStatus next) {
    _status = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _session.removeEndedListener(_handleSessionEnded);
    super.dispose();
  }
}
