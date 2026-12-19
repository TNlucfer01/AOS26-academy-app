// AOS26: opens links outside the app (WhatsApp Markitech, payment pages).

import 'package:url_launcher/url_launcher.dart';

abstract class ExternalLinkService {
  /// Opens [url] in another app. Returns false when nothing could open it.
  Future<bool> open(Uri url);

  /// Opens [url] in a browser view over the app (a Razorpay payment link,
  /// #15), so closing it comes back to the app.
  Future<bool> openOverApp(Uri url);
}

class UrlLauncherLinkService implements ExternalLinkService {
  @override
  Future<bool> open(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

  @override
  Future<bool> openOverApp(Uri url) => launchUrl(url, mode: LaunchMode.inAppBrowserView);
}
