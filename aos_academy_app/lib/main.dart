// AOS26: Academy app entry point. Real API, the phone's secure storage for
// the login token, and the phone's browser or WhatsApp for outside links.

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api/http_academy_api.dart';
import 'app.dart';
import 'auth/token_store.dart';

void main() {
  runApp(
    AcademyApp(
      api: HttpAcademyApi(baseUrl: HttpAcademyApi.defaultBaseUrl),
      tokens: SecureTokenStore(),
      openUrl: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
    ),
  );
}
