// AOS26: round-trip tests verifying every WireFixtures builder parses cleanly
// through its corresponding domain model's `fromJson`.

import 'package:aos_academy_app/domain/models/academy.dart';
import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/attempt_review.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/home_activity.dart';
import 'package:aos_academy_app/domain/models/home_summary.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/academy_profile.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../testing/fakes/services/wire_fixtures.dart';
import '../../testing/models/fake_academy.dart';
import '../../testing/models/fake_assessments.dart';
import '../../testing/models/fake_competitions.dart';
import '../../testing/models/fake_students.dart';

void main() {
  test('WireFixtures round-trip through domain fromJson parsers', () {
    final academy = defaultFakeAcademies().first;
    final fakeStudents = defaultFakeStudents();
    final student = fakeStudents.first.student;
    final comp = defaultFakeCompetitions().first;
    final reg = defaultFakeRegistrations().first;
    final assessment = defaultFakeAssessments().first;

    final parsedAcademy = Academy.fromJson(WireFixtures.academy(academy));
    expect(parsedAcademy.id, academy.id);
    expect(parsedAcademy.name, academy.name);

    final parsedHome = HomeSummary.fromJson({'home': WireFixtures.homeSummary(academy)});
    expect(parsedHome.academyName, academy.name);

    final parsedActivity = HomeActivity.fromJson({'activity': WireFixtures.homeActivity(academy.activity)});
    expect(parsedActivity.waitingApproval.length, academy.activity.waitingApproval.length);

    final parsedProfile = AcademyProfile.fromJson(WireFixtures.profile(academy, markitechWhatsapp: '+91 98765 43210'));
    expect(parsedProfile.name, academy.name);

    final parsedStudent = Student.fromJson(WireFixtures.student(student));
    expect(parsedStudent.id, student.id);
    expect(parsedStudent.status, student.status);

    final parsedStudentList = StudentList.fromJson(WireFixtures.studentList([student]));
    expect(parsedStudentList.students.single.id, student.id);

    final parsedSavedStudent = SavedStudent.fromJson(
      WireFixtures.savedStudent(student, username: 'AB10011', password: 'secret'),
    );
    expect(parsedSavedStudent.student.id, student.id);
    expect(parsedSavedStudent.login?.username, 'AB10011');

    final parsedStudentPage = StudentPage.fromJson(WireFixtures.studentPage(fakeStudents.first));
    expect(parsedStudentPage.detail.student.id, student.id);
    expect(parsedStudentPage.results.length, fakeStudents.first.results.length);
    final withResults = fakeStudents.firstWhere((s) => s.results.isNotEmpty);
    expect(
      StudentPage.fromJson(WireFixtures.studentPage(withResults)).results.map((r) => r.attemptId),
      withResults.results.map((r) => r.attemptId),
    );

    final compMap = WireFixtures.competition(comp, seatsLeft: 8, myCount: 1, myPaidCount: 1);
    final parsedComp = Competition.fromJson(compMap);
    expect(parsedComp.id, comp.id);
    expect(parsedComp.status, comp.status);

    final parsedEntries = CompetitionEntries.fromJson(
      WireFixtures.competitionEntries(compMap, [reg], unpaidNote: 'Note'),
    );
    expect(parsedEntries.registrations.single.id, reg.id);

    final parsedRegisterChoices = RegisterChoices.fromJson(
      WireFixtures.registerChoices(compMap, [(student: student, registered: false)]),
    );
    expect(parsedRegisterChoices.students.single.id, student.id);

    final parsedRegisterResult = RegisterResult.fromJson(
      WireFixtures.registerResult(registrationIds: [1, 2], free: false, totalPaise: 30000),
    );
    expect(parsedRegisterResult.registrationIds, [1, 2]);

    final parsedPayLink = PayLink.fromJson(WireFixtures.payLink(500, 'https://rzp.io/i/500', 15000));
    expect(parsedPayLink.paymentId, 500);

    final parsedPayment = AcademyPayment.fromJson(
      WireFixtures.payment(id: 500, amountPaise: 15000, competitionId: comp.id, state: PaymentState.needsLook),
    );
    expect(parsedPayment.state, PaymentState.needsLook);
    expect(parsedPayment.paid, isTrue);

    final parsedForm = AssessmentForm.fromJson(
      WireFixtures.assessmentForm(creditsLeft: 10, students: [student], levels: fakeLevelMixes()),
    );
    expect(parsedForm.creditsLeft, 10);

    final assessmentMap = WireFixtures.assessment(
      assessment,
      pickedStudents: [student],
      levels: [student.level],
      full: true,
    );
    final parsedAssessment = Assessment.fromJson(assessmentMap);
    expect(parsedAssessment.id, assessment.id);
    expect(parsedAssessment.status, assessment.status);

    final parsedSendResult = SendResult.fromJson(WireFixtures.sendResult(assessmentMap, 1));
    expect(parsedSendResult.creditsHeld, 1);

    final parsedResults = AssessmentResults.fromJson(WireFixtures.assessmentResults(assessment, [student]));
    expect(parsedResults.id, assessment.id);
    for (final row in parsedResults.levels.expand((l) => l.rows)) {
      expect(row.attemptId, assessment.attemptIdFor(row.studentId));
    }

    // Attempt review (#82): a skipped question with no answer row has null answer and time.
    final parsedReview = AttemptReview.fromJson(
      WireFixtures.attemptReview(
        const FakeAttemptReview(
          id: 101,
          academyId: 1,
          score: 1,
          questions: [
            FakeAttemptQuestion(1, 'add_sub', [45, 12, -8], 49, 49, AttemptQuestionResult.right, 6000),
            FakeAttemptQuestion(2, 'divide', [96, 8], 12, null, AttemptQuestionResult.skipped, null),
          ],
        ),
      ),
    );
    expect(parsedReview.attemptId, 101);
    expect(parsedReview.outOf, 2);
    expect(parsedReview.rankWords, 'Rank 1 in Level 2');
    expect(parsedReview.byType.map((t) => '${t.typeWords} ${t.right}/${t.total}'), ['Add / subtract 1/1', 'Divide 0/1']);
    expect(parsedReview.questions.first.sum, '45 + 12 - 8');
    expect(parsedReview.questions.last.answerGiven, isNull);
    expect(parsedReview.questions.last.timeTakenMs, isNull);
    expect(parsedReview.questions.last.result, AttemptQuestionResult.skipped);
  });
}
