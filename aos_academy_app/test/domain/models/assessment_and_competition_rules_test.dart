// AOS26: plain unit tests for Assessment and Competition domain rules.

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Assessment rules', () {
    const anu = AssessmentStudent(id: 1, name: 'Anu', level: 1, levelName: 'Level 1');
    const meena = AssessmentStudent(id: 2, name: 'Meena', level: 2, levelName: 'Level 2');
    const priya = AssessmentStudent(id: 3, name: 'Priya', level: 5, levelName: 'Level 5');

    test('AssessmentStatus parses valid wire values and rejects unknown ones', () {
      expect(AssessmentStatus.fromWire('draft'), AssessmentStatus.draft);
      expect(AssessmentStatus.fromWire('sent'), AssessmentStatus.sent);
      expect(AssessmentStatus.fromWire('closed'), AssessmentStatus.closed);
      expect(() => AssessmentStatus.fromWire('mystery'), throwsFormatException);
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
        statusWords: 'Closed',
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
          statusWords: canRegister ? 'Registration' : 'Marked',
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

    test('CompetitionStatus parses valid wire values and rejects unknown ones', () {
      expect(CompetitionStatus.fromWire('registration_open'), CompetitionStatus.registrationOpen);
      expect(CompetitionStatus.fromWire('exam_live'), CompetitionStatus.examLive);
      expect(CompetitionStatus.fromWire('marked'), CompetitionStatus.marked);
      expect(CompetitionStatus.fromWire('results_released'), CompetitionStatus.resultsReleased);
      expect(() => CompetitionStatus.fromWire('unknown'), throwsFormatException);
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
      expect(unpaid.canWithdraw(closed), isFalse);
      expect(unpaid.canMove(open), isTrue);
      expect(unpaid.canMove(closed), isFalse);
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
}
