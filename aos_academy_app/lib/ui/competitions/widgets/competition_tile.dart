// AOS26: one competition's facts in one line: date, fee and seats left.

import '../../../domain/models/competition.dart';
import '../../../utils/dates.dart';
import '../../../utils/money.dart';
import '../../../utils/text.dart';

/// "20 Jan 2027 · ₹150 per student · 7 seats left"
String competitionFacts(Competition c) => '${formatDay(c.examOpensAt)} · ${competitionCost(c)}';

/// "₹150 per student · 7 seats left", the facts after the date.
String competitionCost(Competition c) => [
      c.free ? 'Free' : '${formatRupees(c.feePerStudentPaise)} per student',
      '${plural(c.seatsLeft, 'seat')} left',
    ].join(' · ');

/// "2 of your students, 1 not paid", or null when none are entered.
String? myEntriesWords(Competition c) {
  if (c.myCount == 0) return null;
  final students = c.myCount == 1 ? '1 of your students' : '${c.myCount} of your students';
  return c.myUnpaidCount == 0 ? students : '$students, ${c.myUnpaidCount} not paid';
}

/// "20 Jan 2027 · ₹150 per student", the list row's first fact line.
String competitionWhen(Competition c) =>
    '${formatDay(c.examOpensAt)} · ${c.free ? 'Free' : '${formatRupees(c.feePerStudentPaise)} per student'}';

/// "7 seats left", the list row's second fact line.
String competitionSeats(Competition c) => '${plural(c.seatsLeft, 'seat')} left';
