// AOS26: focused tests for NewAssessmentViewModel credit math and step routing.

import 'package:aos_academy_app/data/repositories/assessments/assessments_repository_remote.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/ui/new_assessment/view_models/new_assessment_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('NewAssessmentViewModel computes creditsNeeded, missingCredits, and canGoOn', () async {
    final api = FakeApiClient();
    api.academies.first.creditsLeft = 1;
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: FakeTokenStorageService());
    final assessments = AssessmentsRepositoryRemote(apiClient: api);
    addTearDown(() {
      assessments.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    final vm = NewAssessmentViewModel(assessmentsRepository: assessments);
    await _pumpMicrotasks();
    addTearDown(vm.dispose);

    expect(vm.canGoOn, isFalse, reason: 'step 0 requires a name');
    vm.name = 'Friday test';
    expect(vm.canGoOn, isTrue);

    vm.next();
    expect(vm.step, 1);
    expect(vm.canGoOn, isFalse, reason: 'step 1 requires at least one student');

    vm.toggle(11);
    vm.toggle(13);
    expect(vm.creditsNeeded, 2);
    expect(vm.missingCredits, 1);
    expect(vm.canGoOn, isTrue);

    vm.next(); // step 2: questions (prefilled)
    vm.next(); // step 3: review
    expect(vm.step, 3);
    expect(vm.canGoOn, isFalse, reason: 'cannot send while credits are short');

    vm.removeStudents();
    expect(vm.step, 1);
    vm.toggle(13);
    expect(vm.creditsNeeded, 1);
    expect(vm.missingCredits, 0);
  });
}
