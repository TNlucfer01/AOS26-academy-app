// AOS26: opening a link when the phone has no app for it.

import 'package:aos_academy_app/data/services/external_link_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('plugins.flutter.io/url_launcher');

  test('an Android phone with no app for the link: false, not an error', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    expect(await UrlLauncherLinkService().open(Uri.parse('tel:+919876543210')), isFalse);
    expect(await UrlLauncherLinkService().openOverApp(Uri.parse('https://rzp.io/i/abc')), isFalse);
  });
}
