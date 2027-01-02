// AOS26: plain unit tests for Assessment and Competition domain rules.

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Assessment rules', () {
    const anu = AssessmentStudent(id: 1, name: 'Anu', level: 1, levelName: 'Level 1');
    const meena = AssessmentStudent(id: 2, name: 'Meena', level: 2, levelName: 'Level 2');
    const priya = AssessmentStudent(id: 3, name: 'Priya', level: 5, levelName: 'Level 5');

    test('AssessmentStatus parses valid wire values and survives unknown ones', () {
      expect(AssessmentStatus.fromWire('draft'), AssessmentStatus.draft);
      expect(AssessmentStatus.fromWire('sent'), AssessmentStatus.sent);
      expect(AssessmentStatus.fromWire('closed'), AssessmentStatus.closed);
      expect(AssessmentStatus.fromWire('mystery').wire, '', reason: 'a newer server may know more');
    });

    test('closed early, it ended when it was closed, not at the time it was set to end', () {
      final json = {
        'id': 4,
        'name': 'Weekly 14',
        'status': 'closed',
        'statusWords': 'Ended',
        'timeLimitMinutes': 10,
        'endsAt': '2027-01-18T14:30:00.000Z',
        'closedAt': '2027-01-17T09:00:00.000Z',
      };
      final results = {'assessment': json, 'took': 0, 'assigned': 0, 'levels': <Object>[], 'notTaken': <Object>[]};
      expect(Assessment.fromJson(json).endsAt, DateTime.utc(2027, 1, 17, 9));
      expect(AssessmentResults.fromJson(results).endsAt, DateTime.utc(2027, 1, 17, 9));
      expect(Assessment.fromJson({...json, 'closedAt': null}).endsAt, DateTime.utc(2027, 1, 18, 14, 30));
    });

    test('canAddStudent and addableStudents exclude existing students and unsupported levels', () {
      const assessment = Assessment(
        id: 10,
        name: 'Weekly 13',
        status: AssessmentStatus.sent,
        statusWords: 'Running',
        timeLimitMinutes: 10,
        levels: [1, 2],
        students: [anu],
      );

      expect(assessment.running, isTrue);
      expect(assessment.canAddStudent(anu), isFalse);
      expect(assessment.canAddStudent(meena), isTrue);
      expect(assessment.canAddStudent(priya), isFalse);
      expect(assessment.addableStudents([anu, meena, priya]), [meena]);
    });

    test('AssessmentResults gates actions by status and started flag', () {
      const waiting = NotTaken(studentId: 2, name: 'Meena', levelName: 'Level 2');
      const taking = NotTaken(studentId: 3, name: 'Priya', levelName: 'Level 2', started: true);

      const running = AssessmentResults(
        id: 10,
        name: 'Weekly 13',
        status: AssessmentStatus.sent,
        statusWords: 'Running',
        took: 1,
        assigned: 3,
        notTaken: [waiting, taking],
      );
      expect(running.canClose, isTrue);
      expect(running.canMoveEnd, isTrue);
      expect(running.canAddStudents, isTrue);
      expect(running.canRemind, isTrue);
      expect(running.canRemove(waiting), isTrue);
      expect(running.canRemove(taking), isFalse);

      const runningAllDone = AssessmentResults(
        id: 10,
        name: 'Weekly 13',
        status: AssessmentStatus.sent,
        statusWords: 'Running',
        took: 3,
        assigned: 3,
      );
      expect(runningAllDone.canRemind, isFalse);

      const closed = AssessmentResults(
        id: 10,
        name: 'Weekly 13',
        status: AssessmentStatus.closed,
        statusWords: 'Ended',
        took: 1,
        assigned: 3,
        notTaken: [waiting],
      );
      expect(closed.closed, isTrue);
      expect(closed.canClose, isFalse);
      expect(closed.canMoveEnd, isFalse);
      expect(closed.canAddStudents, isFalse);
      expect(closed.canRemind, isFalse);
      expect(closed.canRemove(waiting), isFalse);
    });
  });

  group('Competition rules', () {
    Competition competition({required bool canRegister, int fee = 15000, int slotCount = 2}) => Competition(
          id: 1,
          name: 'Open Cup',
          examOpensAt: DateTime.utc(2027, 2, 1, 3, 30),
          feePerStudentPaise: fee,
          seats: 50,
          seatsLeft: 40,
          status: canRegister ? CompetitionStatus.registrationOpen : CompetitionStatus.marked,
          statusWords: canRegister ? 'Registration open' : 'Marked',
          canRegister: canRegister,
          slots: [
            for (var i = 0; i < slotCount; i += 1) CompetitionSlot(hour: 9 + i, label: '${9 + i}:00–${10 + i}:00'),
          ],
        );

    const paid = Registration(
      id: 1,
      studentId: 11,
      studentName: 'Anu',
      levelName: 'Level 1',
      slot: 9,
      slotLabel: '09:00–10:00',
      paid: true,
      paidWords: 'Paid',
    );
    const unpaid = Registration(
      id: 2,
      studentId: 12,
      studentName: 'Anitha',
      levelName: 'Level 2',
      slot: 9,
      slotLabel: '09:00–10:00',
      paid: false,
      paidWords: 'Not paid',
    );

    test('CompetitionStatus parses valid wire values and survives unknown ones', () {
      expect(CompetitionStatus.fromWire('registration_open'), CompetitionStatus.registrationOpen);
      expect(CompetitionStatus.fromWire('exam_live'), CompetitionStatus.examLive);
      expect(CompetitionStatus.fromWire('marked'), CompetitionStatus.marked);
      expect(CompetitionStatus.fromWire('results_released'), CompetitionStatus.resultsReleased);
      expect(CompetitionStatus.fromWire('unknown').wire, '', reason: 'a newer server may know more');
    });

    test('feeTotal, unpaid, canPay, withdrawable, canWithdraw, and canMove reflect model state', () {
      final open = competition(canRegister: true);
      final closed = competition(canRegister: false);
      final singleSlot = competition(canRegister: true, slotCount: 1);

      expect(open.feeTotal(3), 45000);
      expect(paid.withdrawable, isFalse);
      expect(unpaid.withdrawable, isTrue);
      expect(paid.canWithdraw(open), isFalse);
      expect(unpaid.canWithdraw(open), isTrue);
      expect(unpaid.canWithdraw(closed), isTrue, reason: 'the server says why not (AD-18)');
      expect(unpaid.canMove(open), isTrue);
      expect(unpaid.canMove(closed), isTrue);
      expect(unpaid.canMove(singleSlot), isFalse);

      final openEntries = CompetitionEntries(competition: open, registrations: const [paid, unpaid]);
      expect(openEntries.unpaid, [unpaid]);
      expect(openEntries.canPay, isTrue);

      final paidEntries = CompetitionEntries(competition: open, registrations: const [paid]);
      expect(paidEntries.canPay, isFalse);

      final closedEntries = CompetitionEntries(competition: closed, registrations: const [unpaid]);
      expect(closedEntries.canPay, isFalse);
    });
  });

  group('Student and Payment rules', () {
    test('StudentStatus parses valid wire values and survives unknown ones', () {
      expect(StudentStatus.fromWire('waiting_approval'), StudentStatus.waitingApproval);
      expect(StudentStatus.fromWire('active'), StudentStatus.active);
      expect(StudentStatus.fromWire('suspended').wire, '', reason: 'a newer server may know more');
    });

    test('PaymentState parses valid wire values and AcademyPayment.paid reflects settled states', () {
      expect(PaymentState.fromWire('waiting'), PaymentState.waiting);
      expect(PaymentState.fromWire('paid'), PaymentState.paid);
      expect(PaymentState.fromWire('needs_look'), PaymentState.needsLook);
      expect(PaymentState.fromWire('failed'), PaymentState.failed);
      expect(PaymentState.fromWire('other').wire, '', reason: 'a newer server may know more');

      const waiting = AcademyPayment(id: 1, amountPaise: 100, state: PaymentState.waiting, stateWords: 'Waiting', done: false);
      const paid = AcademyPayment(id: 2, amountPaise: 100, state: PaymentState.paid, stateWords: 'Paid', done: true);
      const needsLook = AcademyPayment(id: 3, amountPaise: 100, state: PaymentState.needsLook, stateWords: 'Paid', done: true);
      const failed = AcademyPayment(id: 4, amountPaise: 100, state: PaymentState.failed, stateWords: 'Failed', done: true);

      expect(waiting.paid, isFalse);
      expect(paid.paid, isTrue);
      expect(needsLook.paid, isTrue);
      expect(failed.paid, isFalse);
    });

    test('LevelChoice.listFromJson parses level choices and handles null', () {
      expect(LevelChoice.listFromJson(null), isEmpty);
      final choices = LevelChoice.listFromJson([
        {'value': 0, 'words': 'Pre-level'},
        {'value': 1, 'words': 'Level 1'},
      ]);
      expect(choices.length, 2);
      expect(choices[0].value, 0);
      expect(choices[0].words, 'Pre-level');
      expect(choices[1].value, 1);
      expect(choices[1].words, 'Level 1');
    });
  });
}
