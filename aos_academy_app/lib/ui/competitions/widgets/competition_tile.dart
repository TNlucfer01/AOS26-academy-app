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

/// "12 of your students took the exam", once results are out; null from an older server
/// or when none were entered.
String? mySatWords(Competition c) {
  final sat = c.mySatCount;
  if (sat == null || c.myCount == 0) return null;
  return sat == 1 ? '1 of your students took the exam' : '$sat of your students took the exam';
}

/// The card's last line: "Registration closes 20 Jan, 9 am", "Results come by
/// 30 Dec" or "Best: Harini, rank 3", or null when the server sent none.
String? competitionNote(Competition c) {
  final closes = c.registrationClosesAt;
  if (c.status == CompetitionStatus.registrationOpen && closes != null) {
    return 'Registration closes ${formatDayShortTime(closes)}';
  }
  final best = c.myBest;
  if (c.status == CompetitionStatus.resultsReleased) {
    return best == null ? null : 'Best: ${best.studentName}, rank ${best.rank}';
  }
  final due = c.resultsDueAt;
  return due == null ? null : 'Results come by ${formatDayMonth(due)}';
}

/// "20 Jan 2027 · ₹150 per student", the list row's first fact line.
String competitionWhen(Competition c) =>
    '${formatDay(c.examOpensAt)} · ${c.free ? 'Free' : '${formatRupees(c.feePerStudentPaise)} per student'}';

/// "7 seats left", the list row's second fact line.
String competitionSeats(Competition c) => '${plural(c.seatsLeft, 'seat')} left';
