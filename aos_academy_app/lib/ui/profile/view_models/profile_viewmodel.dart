// AOS26: A-04 Profile (ticket #5): the academy's details from the server,
// Change password, Help (WhatsApp Markitech) and Log out. Plan and payments
// is added by its own ticket.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/auth/auth_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/academy_profile.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/whatsapp.dart';
import '../../core/command_api_error.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({required AuthRepository authRepository}) : _auth = authRepository {
    load = ScreenLoader<AcademyProfile>(_auth.getProfile);
    logout = Command0<void>(_auth.logout);
    openHelp = Command0<void>(_openHelp);
  }

  final AuthRepository _auth;

  late final ScreenLoader<AcademyProfile> load;
  late final Command0<void> logout;
  late final Command0<void> openHelp;

  AcademyProfile? get profile => load.value;

  /// Why the details could not be loaded, in the server's words.
  String? get loadError => load.errorMessage;

  /// Why Help could not open, or null.
  String? get helpError => openHelp.apiError?.message;

  Uri? get helpLink => whatsappLink(profile?.markitechWhatsapp);

  Future<Result<void>> _openHelp() async {
    final link = helpLink;
    if (link == null) {
      return const Result.failure(ApiException(
        status: 0,
        code: 'NO_HELP_NUMBER',
        message: "Markitech's WhatsApp number isn't set yet.",
      ));
    }
    if (await _auth.openLink(link)) return const Result.ok(null);
    return const Result.failure(ApiException(status: 0, code: 'LINK_NOT_OPENED', message: noWhatsAppMessage));
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
