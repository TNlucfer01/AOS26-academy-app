// AOS26: opens links outside the app (WhatsApp Markitech, payment pages).

import 'package:url_launcher/url_launcher.dart';

abstract class ExternalLinkService {
  /// Opens [url] in another app. Returns false when nothing could open it.
  Future<bool> open(Uri url);
}

class UrlLauncherLinkService implements ExternalLinkService {
  @override
  Future<bool> open(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);
}
