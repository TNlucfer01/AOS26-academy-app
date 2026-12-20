// AOS26: HomeRepository refreshes automatically when sibling repositories mutate.

import 'package:aos_academy_app/data/repositories/assessments/assessments_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/competitions/competitions_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/home/home_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/students/students_repository_remote.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/fake_external_link_service.dart';
import '../../../../testing/fakes/services/fake_token_storage_service.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('HomeRepository refreshes when students, assessments, or competitions mutate', () async {
    final api = FakeApiClient();
    final tokens = FakeTokenStorageService();
    final links = FakeExternalLinkService();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: tokens);
    final students = StudentsRepositoryRemote(apiClient: api);
    final competitions = CompetitionsRepositoryRemote(apiClient: api, links: links);
    final assessments = AssessmentsRepositoryRemote(apiClient: api);
    final home = HomeRepositoryRemote(
      apiClient: api,
      authRepository: auth,
      studentsRepository: students,
      assessmentsRepository: assessments,
      competitionsRepository: competitions,
    );
    addTearDown(() {
      home.dispose();
      assessments.dispose();
      competitions.dispose();
      students.dispose();
      auth.dispose();
    });

    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    final before = api.homeCalls;

    await students.changeLevel([11], toLevel: 2, reason: 'Ready');
    await _pumpMicrotasks();
    expect(api.homeCalls, before + 1);

    await assessments.saveDraft(AssessmentDraft(
      name: 'Draft check',
      timeLimitMinutes: 10,
      endsAt: DateTime.utc(2027, 2, 1, 12),
      studentIds: const [11],
      countsByLevel: const {1: QuestionCounts(addSub: 10)},
    ));
    await _pumpMicrotasks();
    expect(api.homeCalls, before + 2);

    await competitions.pay(1, [2]); // creates payment 500
    api.settlePayment(500);
    await competitions.getPayment(500);
    await _pumpMicrotasks();
    expect(api.homeCalls, before + 3);
  });

  test('HomeRepository loads the logo once per login and forgets it on Log out', () async {
    final api = FakeApiClient();
    api.academies.first.logoUrl = 'data:image/png;base64,iVBORw0KGgo=';
    final tokens = FakeTokenStorageService();
    final links = FakeExternalLinkService();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: tokens);
    final students = StudentsRepositoryRemote(apiClient: api);
    final competitions = CompetitionsRepositoryRemote(apiClient: api, links: links);
    final assessments = AssessmentsRepositoryRemote(apiClient: api);
    final home = HomeRepositoryRemote(
      apiClient: api,
      authRepository: auth,
      studentsRepository: students,
      assessmentsRepository: assessments,
      competitionsRepository: competitions,
    );
    addTearDown(() {
      home.dispose();
      assessments.dispose();
      competitions.dispose();
      students.dispose();
      auth.dispose();
    });

    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await home.refresh();
    await home.refresh();
    await _pumpMicrotasks();
    expect(home.logo, isNotNull);
    expect(home.logo!.take(4), [0x89, 0x50, 0x4E, 0x47], reason: 'the data URL is decoded to the PNG bytes');
    expect(api.logoCalls, 1);

    await auth.logout();
    await _pumpMicrotasks();
    expect(home.logo, isNull);

    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await home.refresh();
    await _pumpMicrotasks();
    expect(api.logoCalls, 2, reason: 'a new login loads the logo again');
  });

  test('HomeRepository loads an http(s) or relative logoUrl, and falls back to null when unreadable', () async {
    final api = FakeApiClient();
    const logoBytes = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
    api.hostedFiles['https://cdn.example.test/sri-logo.png'] = logoBytes;
    api.academies.first.logoUrl = 'https://cdn.example.test/sri-logo.png';
    final tokens = FakeTokenStorageService();
    final links = FakeExternalLinkService();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: tokens);
    final students = StudentsRepositoryRemote(apiClient: api);
    final competitions = CompetitionsRepositoryRemote(apiClient: api, links: links);
    final assessments = AssessmentsRepositoryRemote(apiClient: api);
    final home = HomeRepositoryRemote(
      apiClient: api,
      authRepository: auth,
      studentsRepository: students,
      assessmentsRepository: assessments,
      competitionsRepository: competitions,
    );
    addTearDown(() {
      home.dispose();
      assessments.dispose();
      competitions.dispose();
      students.dispose();
      auth.dispose();
    });

    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await home.refresh();
    await _pumpMicrotasks();
    expect(home.logo, logoBytes);

    // Unreadable / 404 URL falls back to null without crashing.
    await auth.logout();
    api.academies.first.logoUrl = 'https://cdn.example.test/missing.png';
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    await home.refresh();
    await _pumpMicrotasks();
    expect(home.logo, isNull);
  });
}
