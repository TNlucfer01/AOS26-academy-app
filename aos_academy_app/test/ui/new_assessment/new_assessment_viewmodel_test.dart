// AOS26: focused tests for NewAssessmentViewModel credit math and step routing.

import 'dart:io';

import 'package:aos_academy_app/data/repositories/academy_changes.dart';
import 'package:aos_academy_app/data/repositories/assessments/assessments_repository.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/ui/core/command_api_error.dart';
import 'package:aos_academy_app/ui/new_assessment/view_models/assessment_draft_form.dart';
import 'package:aos_academy_app/ui/new_assessment/view_models/new_assessment_viewmodel.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../testing/fakes/services/fake_api_client.dart';
import '../../../testing/fakes/services/fake_token_storage_service.dart';

Future<void> _pumpMicrotasks([int ticks = 5]) async {
  for (var i = 0; i < ticks; i += 1) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  // The server has it and told the parents, but the answer was lost. It refuses a save of a sent test.
  test('Send again after a lost answer sends again, and does not save the draft first', () async {
    final api = FakeApiClient();
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final assessments = AssessmentsRepository(apiClient: api, changes: AcademyChanges());
    addTearDown(() {
      assessments.dispose();
      auth.dispose();
    });
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);
    final vm = NewAssessmentViewModel(assessmentsRepository: assessments);
    await _pumpMicrotasks();
    addTearDown(vm.dispose);
    vm.name = 'Friday test';
    vm.toggle(13);
    await vm.saveDraft.execute();
    final id = vm.assessmentId!;

    final gate = api.hold('POST /assessments/$id/send');
    final sending = vm.send.execute();
    await _pumpMicrotasks();
    gate.completeError(const SocketException('lost'));
    await sending;
    expect(vm.send.result, isA<Failure<SendResult>>());

    api.refuse('PUT /assessments/$id', code: 'NOT_DRAFT', message: 'This assessment was already sent.');
    await vm.send.execute();
    expect(vm.send.result, isA<Ok<SendResult>>());
    expect(api.savedDrafts, hasLength(1), reason: 'nothing changed since the first save');

    vm.name = 'Saturday test';
    await vm.send.execute();
    expect(vm.send.apiError?.code, 'NOT_DRAFT', reason: 'an edit is saved first');
  });

  test('NewAssessmentViewModel computes creditsNeeded, missingCredits, and canGoOn', () async {
    final api = FakeApiClient();
    api.academies.first.creditsLeft = 1;
    final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
    final assessments = AssessmentsRepository(apiClient: api, changes: AcademyChanges());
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

  group('while the draft is being saved or sent', () {
    late NewAssessmentViewModel vm;

    /// A test for one student, on its last step (3, the review).
    Future<void> atReview() async {
      final api = FakeApiClient();
      final auth = AuthRepository(apiClient: api, tokenStorage: FakeTokenStorageService());
      final assessments = AssessmentsRepository(apiClient: api, changes: AcademyChanges());
      await auth.login(email: api.academies.first.email, password: api.academies.first.password);
      vm = NewAssessmentViewModel(assessmentsRepository: assessments);
      addTearDown(() {
        vm.dispose();
        assessments.dispose();
        auth.dispose();
      });
      await _pumpMicrotasks();
      vm.name = 'Friday test';
      vm.next();
      vm.toggle(11);
      vm.next();
      vm.next();
      expect(vm.step, 3);
    }

    test('Back stays on the step, so what is sent is what the screen shows', () async {
      await atReview();
      final sending = vm.send.execute();
      vm.back();
      expect(vm.step, 3);
      vm.removeStudents();
      expect(vm.step, 3);
      await sending;
    });

    test('a count typed while the draft saves is still unsaved after it', () async {
      await atReview();
      vm.back();
      final saving = vm.saveDraft.execute();
      vm.setCount(vm.levels.single.level, QuestionTypes.addSub, 33);
      await saving;
      expect(vm.saveDraft.completed, isTrue);
      expect(vm.hasUnsavedChanges, isTrue, reason: 'the 33 never went to the server');

      await vm.saveDraft.execute();
      expect(vm.hasUnsavedChanges, isFalse);
    });
  });

  test('AssessmentDraftForm plain unit tests for step rules, credits, and error-to-step mapping', () {
    final form = AssessmentDraftForm(clock: () => DateTime.utc(2027, 1, 10, 5));
    form.applyLoaded(
      AssessmentForm(
        creditsLeft: 2,
        students: const [
          AssessmentStudent(id: 1, name: 'Anu', level: 1, levelName: 'Level 1'),
          AssessmentStudent(id: 2, name: 'Bala', level: 5, levelName: 'Level 5'),
        ],
        levels: [
          const LevelMix(level: 1, levelName: 'Level 1', types: [QuestionTypes.addSub], usualMix: QuestionCounts(addSub: 50)),
          const LevelMix(
            level: 5,
            levelName: 'Level 5',
            types: [QuestionTypes.addSub, QuestionTypes.multiply],
            usualMix: QuestionCounts(addSub: 40, multiply: 10),
          ),
        ],
      ),
      null,
    );

    expect(form.canGoOn(), isFalse);
    form.name = 'Quiz';
    expect(form.canGoOn(), isTrue);
    form.timeLimitMinutes = -1;
    expect(form.canGoOn(), isFalse);
    form.timeLimitMinutes = 0;
    expect(form.canGoOn(), isFalse);
    form.timeLimitMinutes = 15;
    expect(form.canGoOn(), isTrue);
    form.next();
    expect(form.step, 1);

    form.toggle(1);
    form.toggle(2);
    expect(form.levels.map((l) => l.level), [1, 5]);
    form.next();
    expect(form.step, 2);
    expect(form.canGoOn(), isTrue);

    form.setCount(1, QuestionTypes.addSub, 0);
    expect(form.canGoOn(), isFalse, reason: 'each picked level needs at least 1 question');
    form.setCount(1, QuestionTypes.addSub, 25);
    expect(form.canGoOn(), isTrue);

    form.next();
    expect(form.step, 3);
    expect(form.creditsLeft, 2);
    expect(form.missingCredits, 0);
    form.serverCreditsLeft = 1;
    expect(form.creditsLeft, 1);
    expect(form.missingCredits, 1);
    expect(form.canGoOn(), isFalse);

    form.jumpToErrorField('countsByLevel.5.multiply');
    expect(form.step, 2);
    form.jumpToErrorField('studentIds');
    expect(form.step, 1);
    form.jumpToErrorField('name');
    expect(form.step, 0);
  });

  group('a new test starts ready to send (AD-40)', () {
    const anu = AssessmentStudent(id: 1, name: 'Anu', level: 1, levelName: 'Level 1');
    const bala = AssessmentStudent(id: 2, name: 'Bala', level: 2, levelName: 'Level 2');

    AssessmentDraftForm opened({
      List<AssessmentStudent> students = const [anu, bala],
      QuestionCounts level2 = const QuestionCounts(addSub: 50),
      String? suggestedName = 'Test 15',
    }) =>
        AssessmentDraftForm(clock: () => DateTime.utc(2027, 1, 10, 5))
          ..applyLoaded(
            AssessmentForm(
              creditsLeft: 1,
              students: students,
              suggestedName: suggestedName,
              levels: [
                const LevelMix(
                  level: 1,
                  levelName: 'Level 1',
                  types: [QuestionTypes.addSub],
                  usualMix: QuestionCounts(addSub: 50),
                ),
                LevelMix(level: 2, levelName: 'Level 2', types: const [QuestionTypes.addSub], usualMix: level2),
              ],
            ),
            null,
          );

    test('named, with everyone picked, on the review', () {
      final form = opened();
      expect(form.step, 3);
      expect(form.toDraft().name, 'Test 15');
      expect(form.picked, {1, 2});
      expect(form.missingCredits, 1, reason: 'the review says so, as always');
    });

    test('a level with no usual questions: on the questions', () {
      expect(opened(level2: const QuestionCounts()).step, 2);
    });

    test('with no students, or an older server, it starts empty on the details', () {
      for (final form in [opened(students: const []), opened(suggestedName: null)]) {
        expect(form.step, 0);
        expect(form.name, isEmpty);
        expect(form.picked, isEmpty);
      }
    });
  });
}
