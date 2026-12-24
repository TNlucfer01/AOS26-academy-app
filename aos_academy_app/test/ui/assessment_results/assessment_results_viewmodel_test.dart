// AOS26: focused tests for AssessmentResultsViewModel changing guard.

import 'dart:async';

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/assessments/assessments_repository.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/services/api/api_exception.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/ui/assessment_results/view_models/assessment_results_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

class _SlowCloseFakeApiClient extends FakeApiClient {
  final completer = Completer<Result<CloseResult>>();

  @override
  Future<Result<CloseResult>> closeAssessment(int id) => completer.future;
}

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('AssessmentResultsViewModel sets changing while a mutating action is running', () async {
    final api = _SlowCloseFakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final assessments = AssessmentsRepository(apiClient: api, changes: AcademyChanges());
    addTearDown(() {
      assessments.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    final vm = AssessmentResultsViewModel(assessmentsRepository: assessments, assessmentId: 9);
    await _pumpMicrotasks();
    addTearDown(vm.dispose);

    expect(vm.changing, isFalse);
    final future = vm.close.execute();
    expect(vm.changing, isTrue);

    api.completer.complete(const Result.failure(ApiException.offline()));
    await future;
    expect(vm.changing, isFalse);
  });
}
