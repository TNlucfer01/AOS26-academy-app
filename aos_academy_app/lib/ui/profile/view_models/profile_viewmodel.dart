// AOS26: A-04 Profile (ticket #5): the academy's details from the server,
// Change password, Help (WhatsApp Markitech) and Log out. Plan and payments
// is added by its own ticket.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_repository.dart';
import '../../../data/repositories/profile/profile_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../data/services/external_link_service.dart';
import '../../../domain/models/academy_profile.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/whatsapp.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required AuthRepository authRepository,
    required ProfileRepository profileRepository,
    required ExternalLinkService links,
  })  : _auth = authRepository,
        _profiles = profileRepository,
        _links = links {
    load = Command0<void>(_load)..execute();
    logout = Command0<void>(_auth.logout);
    openHelp = Command0<void>(_openHelp);
  }

  final AuthRepository _auth;
  final ProfileRepository _profiles;
  final ExternalLinkService _links;

  late final Command0<void> load;
  late final Command0<void> logout;
  late final Command0<void> openHelp;

  AcademyProfile? _profile;
  AcademyProfile? get profile => _profile;

  /// Why the details could not be loaded, in the server's words.
  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  /// Why Help could not open, or null.
  String? get helpError => switch (openHelp.error) {
        final ApiException e => e.message,
        _ => null,
      };

  Uri? get helpLink => whatsappLink(_profile?.markitechWhatsapp);

  Future<Result<void>> _load() async {
    final result = await _profiles.getProfile();
    if (result case Ok(:final value)) {
      _profile = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  Future<Result<void>> _openHelp() async {
    final link = helpLink;
    if (link == null) {
      return const Result.failure(ApiException(
        status: 0,
        code: 'NO_HELP_NUMBER',
        message: "Markitech's WhatsApp number isn't set yet.",
      ));
    }
    await _links.open(link);
    return const Result.ok(null);
  }
}
