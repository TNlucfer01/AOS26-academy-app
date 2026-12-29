// AOS26: Home's tiles, activity and the plan standing (#6). Kept here, not in
// one view model, because the expired banner shows on every tab. Kept fresh
// when students, assessments or competitions change, and forgotten on Log out
// so another academy never sees the last one's tiles or logo.

import 'package:flutter/foundation.dart';

import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../domain/models/home_today.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../academy_changes.dart';
import '../auth/auth_repository.dart';

class HomeRepository extends AcademyRepository {
  HomeRepository({
    required ApiClient apiClient,
    required AuthRepository authRepository,
    required AcademyChanges changes,
  })  : _api = apiClient,
        _auth = authRepository,
        super(changes, shows: const {Fact.students, Fact.assessments, Fact.entries, Fact.plan}) {
    _auth.addListener(_onAuthChanged);
  }

  final ApiClient _api;
  final AuthRepository _auth;

  HomeSummary? _summary;
  HomeActivity? _activity;
  HomeToday? _today;
  Uint8List? _logo;
  bool _logoLoaded = false;

  /// The last summary from the server, or null before the first load.
  HomeSummary? get summary => _summary;

  /// The last activity from the server, or null before the first load.
  HomeActivity? get activity => _activity;

  /// What needs a look today (AD-35), or null before the first load.
  HomeToday? get today => _today;

  /// The academy's logo for the Home header, or null when none is set or it
  /// hasn't loaded yet. Loaded once per login.
  Uint8List? get logo => _logo;

  /// Asks the server again for the summary, the activity and today.
  Future<Result<HomeSummary>> refresh() async {
    if (!_logoLoaded) _loadLogo();
    final results = await (_api.getHome(), _api.getHomeActivity(), _api.getHomeToday()).wait;
    var changed = false;
    if (results.$1 case Ok(:final value)) {
      _summary = value;
      changed = true;
    }
    if (results.$2 case Ok(:final value)) {
      _activity = value;
      changed = true;
    }
    if (results.$3 case Ok(:final value)) {
      _today = value;
      changed = true;
    }
    if (changed) notifyListeners();
    return results.$1;
  }

  /// Needs you, last test, top students and recent assessments (#7).
  Future<Result<HomeActivity>> getActivity() async {
    final result = await _api.getHomeActivity();
    if (result case Ok(:final value)) {
      _activity = value;
      notifyListeners();
    }
    return result;
  }

  Future<void> _loadLogo() async {
    _logoLoaded = true;
    final result = await _api.getLogo();
    if (_auth.status != AuthStatus.loggedIn) return;
    switch (result) {
      case Ok(:final value):
        final bytes = await _resolveLogoBytes(value);
        if (_auth.status != AuthStatus.loggedIn || bytes == null) return;
        _logo = bytes;
        notifyListeners();
      case Failure():
        // Try again on the next refresh; the header just shows the name.
        _logoLoaded = false;
    }
  }

  Future<Uint8List?> _resolveLogoBytes(String? url) async {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.toLowerCase().startsWith('data:')) {
      return _decodeDataUrl(trimmed);
    }
    switch (await _api.fetchBytes(trimmed)) {
      case Ok(:final value):
        return value;
      case Failure():
        _logoLoaded = false;
        return null;
    }
  }

  static Uint8List? _decodeDataUrl(String url) {
    try {
      return UriData.parse(url).contentAsBytes();
    } on FormatException {
      return null;
    }
  }

  /// Home shows a little of everything, so it asks the server again.
  @override
  void onChanged() {
    if (_auth.status == AuthStatus.loggedIn) refresh();
  }

  void _onAuthChanged() {
    if (_auth.status == AuthStatus.loggedIn) return;
    _logoLoaded = false;
    if (_summary != null || _activity != null || _today != null || _logo != null) {
      _summary = null;
      _activity = null;
      _today = null;
      _logo = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
