// AOS26: focused tests for AssessmentsRepository.getAddChoices join and
// mutation notifications.

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/assessments/assessments_repository.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../testing/fakes/services/fake_api_client.dart';
import '../../../../testing/fakes/services/fake_token_storage_service.dart';
import '../../../../testing/models/fake_students.dart';

void main() {
  test('getAddChoices joins assessment and form using domain eligibility rules', () async {
    final api = FakeApiClient();
    api.students
      ..add(FakeStudent(1, fakeStudent(14, 'Meena', 2)))
      ..add(FakeStudent(1, fakeStudent(15, 'Priya', 5)));
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final assessments = AssessmentsRepository(apiClient: api, changes: AcademyChanges());
    addTearDown(() {
      assessments.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    final result = await assessments.getAddChoices(10);
    expect(result, isA<Ok<AddChoices>>());
    final choices = (result as Ok<AddChoices>).value;
    expect(choices.creditsLeft, api.academies.first.creditsLeft);
    expect(choices.students.map((s) => s.id).toList(), [14]);
  });

  test('mutations notify listeners on Ok so ScreenLoader reloads automatically', () async {
    final api = FakeApiClient();
    api.students.add(FakeStudent(1, fakeStudent(14, 'Meena', 2)));
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final assessments = AssessmentsRepository(apiClient: api, changes: AcademyChanges());
    addTearDown(() {
      assessments.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    var notifications = 0;
    assessments.addListener(() => notifications += 1);

    await assessments.addStudents(10, [14]);
    expect(notifications, 1);

    await assessments.removeStudent(10, 14);
    expect(notifications, 2);

    await assessments.close(10);
    expect(notifications, 3);
  });
}
