// AOS26: records the links the app tried to open.

import 'package:aos_academy_app/data/services/external_link_service.dart';

class FakeExternalLinkService implements ExternalLinkService {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return true;
  }
}
