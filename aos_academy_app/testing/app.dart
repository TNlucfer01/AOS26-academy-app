// AOS26: builds the whole app on fake services, for widget tests.

import 'package:aos_academy_app/config/dependencies.dart';
import 'package:aos_academy_app/data/services/api/api_client.dart';
import 'package:aos_academy_app/data/services/api/api_session.dart';
import 'package:aos_academy_app/data/services/external_link_service.dart';
import 'package:aos_academy_app/data/services/file_picker_service.dart';
import 'package:aos_academy_app/data/services/file_save_service.dart';
import 'package:aos_academy_app/data/services/phone_alert_service.dart';
import 'package:aos_academy_app/data/services/token_storage_service.dart';
import 'package:aos_academy_app/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'fakes/services/fake_api_client.dart';
import 'fakes/services/fake_external_link_service.dart';
import 'fakes/services/fake_file_picker_service.dart';
import 'fakes/services/fake_file_save_service.dart';
import 'fakes/services/fake_phone_alert_service.dart';
import 'fakes/services/fake_token_storage_service.dart';

/// The fakes behind one test app. They outlive the widgets, so a test can
/// "close and reopen" the app and keep the saved token.
class FakeServices {
  FakeServices({FakeApiClient? api, FakeTokenStorageService? tokens, FakeExternalLinkService? links})
      : api = api ?? FakeApiClient(),
        tokens = tokens ?? FakeTokenStorageService(),
        links = links ?? FakeExternalLinkService();

  final FakeApiClient api;
  final FakeTokenStorageService tokens;
  final FakeExternalLinkService links;
  final alerts = FakePhoneAlertService();
  final files = FakeFilePickerService();
  final savedFiles = FakeFileSaveService();
}

/// Opens the app on [services] and waits until it settles.
Future<void> pumpAcademyApp(WidgetTester tester, FakeServices services) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiSession>.value(value: services.api.session),
        Provider<ApiClient>.value(value: services.api),
        Provider<TokenStorageService>.value(value: services.tokens),
        Provider<ExternalLinkService>.value(value: services.links),
        Provider<PhoneAlertService>.value(value: services.alerts),
        Provider<FilePickerService>.value(value: services.files),
        Provider<FileSaveService>.value(value: services.savedFiles),
        ...repositories(),
      ],
      child: const AcademyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Closes the app (as if the phone killed it), then opens it again.
Future<void> reopenAcademyApp(WidgetTester tester, FakeServices services) async {
  await tester.pumpWidget(const SizedBox());
  await pumpAcademyApp(tester, services);
}
