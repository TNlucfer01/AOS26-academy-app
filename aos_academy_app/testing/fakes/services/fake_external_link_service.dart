// AOS26: records the links the app tried to open.

import 'package:aos_academy_app/data/services/external_link_service.dart';

class FakeExternalLinkService implements ExternalLinkService {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return opens;
  }

  /// Set false for a phone with nothing to open a link.
  bool opens = true;

  /// Links opened over the app (payment links, #15).
  final List<Uri> openedOverApp = [];

  /// Set false for a payment page that will not open.
  bool overAppOpens = true;

  @override
  Future<bool> openOverApp(Uri url) async {
    openedOverApp.add(url);
    return overAppOpens;
  }
}
