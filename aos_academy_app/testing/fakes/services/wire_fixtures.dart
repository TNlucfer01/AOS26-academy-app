// AOS26: single source of truth for fake backend JSON response shapes.
// Every builder here uses the domain enums' `.wire` values and is verified
// against the corresponding model's `fromJson` in `test/testing/wire_fixtures_test.dart`,
// and against the real server's own answers in
// `test/data/services/api/server_examples_test.dart`.

import 'package:aos_academy_app/domain/models/assessment.dart';
import 'package:aos_academy_app/domain/models/attempt_review.dart';
import 'package:aos_academy_app/domain/models/competition.dart';
import 'package:aos_academy_app/domain/models/exam_day.dart';
import 'package:aos_academy_app/domain/models/home_activity.dart';
import 'package:aos_academy_app/domain/models/home_today.dart';
import 'package:aos_academy_app/domain/models/level.dart';
import 'package:aos_academy_app/domain/models/payment.dart';
import 'package:aos_academy_app/domain/models/student.dart';
import 'package:aos_academy_app/domain/models/student_sums.dart';
import 'package:aos_academy_app/utils/format.dart';

import '../../models/fake_academy.dart';
import '../../models/fake_assessments.dart';
import '../../models/fake_competitions.dart';
import '../../models/fake_students.dart';

abstract final class WireFixtures {
  // ---- Auth, Home, Profile -------------------------------------------------

  static Map<String, dynamic> academy(FakeAcademy a) => {
        'id': a.id,
        'name': a.name,
        'email': a.email,
        'standing': a.standing,
        'standingWords': a.standing == 'expired' ? 'Expired' : 'Active',
        'planEndsAt': a.planEndsAt.toUtc().toIso8601String(),
      };

  static Map<String, dynamic> login(String token, FakeAcademy a) => {
        'token': token,
        'academy': academy(a),
      };

  static Map<String, dynamic> homeSummary(FakeAcademy a) => {
        'academyName': a.name,
        'standing': a.standing,
        'studentsUsed': a.studentsUsed,
        'studentLimit': a.studentLimit,
        'creditsLeft': a.creditsLeft,
        'creditsTotal': a.creditsTotal,
        'daysLeft': a.standing == 'expired' ? 0 : 30,
        'planEndsAt': a.planEndsAt.toUtc().toIso8601String(),
        'planWarning': a.standing == 'expired' ? null : a.planWarning,
        'expiredMessage': a.standing == 'expired'
            ? 'Your plan ended on 31 Jan 2027. Renew to add students and send tests again.'
            : null,
      };

  static Map<String, dynamic> homeToday(HomeToday today) => {
        'studentsToCheck': {
          'total': today.studentsToCheckTotal,
          'students': [
            for (final s in today.studentsToCheck)
              {
                'id': s.id,
                'name': s.name,
                'level': s.level,
                'levelName': s.levelName,
                'reason': 'missed', // the app shows the words only
                'reasonWords': s.reasonWords,
              },
          ],
        },
        'closingToday': [
          for (final t in today.closingToday)
            {
              'assessmentId': t.assessmentId,
              'name': t.name,
              'endsAt': t.endsAt.toUtc().toIso8601String(),
              'notTaken': t.notTaken,
            },
        ],
        'examsToday': [
          for (final e in today.examsToday)
            {
              'competitionId': e.competitionId,
              'name': e.name,
              'slots': [
                for (final s in e.slots) {'slot': 10, 'slotLabel': s.label, 'students': s.students},
              ],
            },
        ],
      };

  static Map<String, dynamic> studentSums(StudentSums sums) => {
        'tests': sums.tests,
        'types': [
          for (final t in sums.types)
            {'type': 'add_sub', 'typeWords': t.typeWords, 'right': t.right, 'total': t.total, 'percent': t.percent},
        ],
      };

  static Map<String, dynamic> examDay(ExamDay day) => {
        'live': true,
        'slots': [
          for (final s in day.slots)
            {
              'slot': 10,
              'slotLabel': s.label,
              'open': s.open,
              'students': [
                for (final p in s.students)
                  {
                    'studentId': p.studentId,
                    'name': p.name,
                    'status': p.status.wire,
                    'statusWords': p.statusWords,
                    'parentPhone': p.parentPhone,
                  },
              ],
            },
        ],
      };

  static Map<String, dynamic> homeActivity(HomeActivity activity) => {
        'needsYou': {
          'waitingApproval': [
            for (final s in activity.waitingApproval)
              {'id': s.id, 'name': s.name, 'level': s.level, 'levelName': s.levelName},
          ],
          'unpaidEntries': [
            for (final c in activity.unpaidEntries)
              {
                'competitionId': c.competitionId,
                'competitionName': c.competitionName,
                'entries': c.entries,
                'amountPaise': c.amountPaise,
              },
          ],
        },
        if (activity.lastTest case final last?)
          'lastTest': {
            'id': last.id,
            'name': last.name,
            'sentAt': last.sentAt?.toUtc().toIso8601String(),
            'levels': [
              for (final l in last.levels)
                {
                  'level': l.level,
                  'levelName': l.levelName,
                  'took': l.took,
                  'averageAccuracy': l.averageAccuracy,
                },
            ],
          },
        'topStudents': [
          for (final s in activity.topStudents)
            {
              'level': s.level,
              'levelName': s.levelName,
              'studentId': s.studentId,
              'name': s.name,
              'averageAccuracy': s.averageAccuracy,
              'tests': s.tests,
            },
        ],
        'recentAssessments': [
          for (final t in activity.recentAssessments)
            {
              'id': t.id,
              'name': t.name,
              'status': t.running ? 'sent' : 'closed',
              'statusWords': t.statusWords,
              'running': t.running,
              'assigned': t.assigned,
              'took': t.took,
              'averageScore': t.averageScore,
            },
        ],
      };

  static Map<String, dynamic> profile(FakeAcademy a, {String? markitechWhatsapp}) => {
        'profile': {
          'id': a.id,
          'name': a.name,
          'ownerName': a.ownerName,
          'phone': a.phone,
          'whatsapp': a.whatsapp,
          'email': a.email,
          'address': a.address,
          'loginEmail': a.email,
        },
        'markitechWhatsapp': markitechWhatsapp,
      };

  // ---- Students ------------------------------------------------------------

  static Map<String, dynamic> student(Student s) => {
        'id': s.id,
        'name': s.name,
        'level': s.level,
        'levelName': s.levelName,
        'status': s.status.wire,
        'statusWords': s.statusWords,
        'rollNo': s.rollNo,
      };

  /// [academyStudents] is every student of the academy, for the whole-academy
  /// counts; [students] is the filtered rows.
  static Map<String, dynamic> studentList(
    List<Student> students, {
    List<Student>? academyStudents,
    List<StatusChoice> statusChoices = studentStatusChoices,
    List<LevelChoice>? levels,
    bool levelCounts = true,
  }) {
    final all = academyStudents ?? students;
    return {
        'students': [for (final s in students) student(s)],
        'total': students.length,
        // Archived students are counted only on their own chip (#92).
        'allCount': all.where((s) => !s.archived).length,
        'statusChoices': [
          for (final c in statusChoices)
            {'value': c.value, 'words': c.words, 'count': all.where((s) => s.status.wire == c.value).length},
        ],
        'levelChoices': [
          for (final c in (levels ?? levelChoices))
            {
              'value': c.value,
              'words': c.words,
              if (levelCounts) 'count': all.where((s) => !s.archived && s.level == c.value).length,
            },
        ],
      };
  }

  static Map<String, dynamic> studentDetail(FakeStudent row) => {
        ...student(row.student),
        'fatherName': row.fatherName,
        'motherName': row.motherName,
        'parentPhone': row.parentPhone,
        'whatsapp': row.whatsapp,
        'email': row.email,
        'username': 'AB${10000 + row.student.id}',
        'hasLogin': !row.student.waitingApproval,
        'addedAt': '2026-11-01T05:00:00.000Z',
        'archivedAt': row.archivedAt?.toUtc().toIso8601String(),
      };

  static Map<String, dynamic> studentLogin(
    String username,
    String password, {
    List<Map<String, dynamic>> sent = const [],
  }) => {'username': username, 'password': password, 'sent': sent};

  /// How a login went on one channel.
  static Map<String, dynamic> loginSent(String channel, String to, {bool fails = false}) {
    final name = channel == 'email' ? 'Email' : 'WhatsApp';
    return {
      'channel': channel,
      'to': to,
      'status': fails ? 'failed' : 'sent',
      'error': fails ? 'the provider refused it' : null,
      'words': fails ? '$name not sent: the provider refused it.' : '$name sent to $to.',
    };
  }

  static Map<String, dynamic> savedStudent(
    Student s, {
    String? username,
    String? password,
    List<Map<String, dynamic>> sent = const [],
  }) => {
        'student': student(s),
        if (username != null && password != null) 'login': studentLogin(username, password, sent: sent),
      };

  /// The rows an import leaves out (#199), in a check and in its result.
  static Map<String, dynamic> importLeftOut({
    required List<({int row, String name, List<String> reasons})> toFix,
    required List<({int row, String name, String reason})> skipped,
  }) => {
        'toFix': [for (final r in toFix) {'row': r.row, 'name': r.name, 'reasons': r.reasons}],
        'skipped': [for (final r in skipped) {'row': r.row, 'name': r.name, 'reason': r.reason}],
      };

  /// One student of Approve several (#200). It sends no password.
  static Map<String, dynamic> approvedOneOfSeveral(
    Student s, {
    required String username,
    required List<Map<String, dynamic>> sent,
  }) => {'id': s.id, 'ok': true, 'student': student(s), 'username': username, 'sent': sent};

  static Map<String, dynamic> notApproved(
    int id,
    String? name, {
    required String code,
    required String message,
    List<String> offers = const [],
  }) => {'id': id, 'ok': false, 'name': name, 'code': code, 'message': message, 'offers': offers};

  /// A lifecycle decision as the server sends it: { ok } or { ok: false, code, reason }.
  static Map<String, dynamic> decision(String? refusal, {String code = 'REFUSED'}) =>
      refusal == null ? {'ok': true} : {'ok': false, 'code': code, 'reason': refusal};

  /// The server's average: one decimal, rounded down (D-99).
  static double? _average(List<num> percents) =>
      percents.isEmpty ? null : floorPercent(percents.reduce((a, b) => a + b) / percents.length);

  static Map<String, dynamic> studentPage(FakeStudent row, {List<String> loginChannels = const ['whatsapp']}) => {
        'student': studentDetail(row),
        'results': [
          for (final r in row.results)
            {
              'attemptId': r.attemptId,
              'assessmentId': r.assessmentId,
              'name': r.name,
              'takenAt': r.takenAt.toUtc().toIso8601String(),
              'level': allLevels.firstWhere((l) => levelNameOf(l) == r.levelName),
              'levelName': r.levelName,
              'score': r.score,
              'outOf': r.outOf,
              'accuracyPercent': r.accuracyPercent,
              'timeTakenSeconds': r.timeTakenSeconds,
              'autoSubmitted': r.autoSubmitted,
            },
        ],
        'averageAccuracyPercent': _average([for (final r in row.results) ?r.accuracyPercent]),
        'certificates': [
          for (final (i, h) in row.levelHistory.indexed)
            {
              'id': i + 1,
              'title': 'Promoted to ${h.toLevelName}',
              'levelName': h.toLevelName,
              'rankInLevel': null,
              'fileUrl': null,
              'createdAt': h.changedAt.toUtc().toIso8601String(),
            },
        ],
        'levelHistory': [
          for (final h in row.levelHistory)
            {
              'fromLevelName': h.fromLevelName,
              'toLevelName': h.toLevelName,
              'note': h.note,
              'changedAt': h.changedAt.toUtc().toIso8601String(),
            },
        ],
        'loginChannels': loginChannels,
        'canDelete': decision(row.deleteBlockedReason, code: 'STUDENT_HAS_HISTORY'),
        'canArchive': decision(row.archiveBlockedReason),
        'canUnarchive': decision(
          row.student.archived ? null : 'This student is not archived.',
          code: 'NOT_ARCHIVED',
        ),
      };

  // ---- Competitions & Payments ---------------------------------------------

  static Map<String, dynamic> competition(
    FakeCompetition c, {
    required int seatsLeft,
    required int myCount,
    required int myPaidCount,
    int? mySatCount,
    Map<String, dynamic>? myBest,
  }) =>
      {
        'id': c.id,
        'code': 'CMP-${c.id}',
        'name': c.name,
        'description': null,
        'examDay': c.examOpensAt.toUtc().toIso8601String().substring(0, 10),
        'fromHour': c.fromHour,
        'toHour': c.toHour,
        'examOpensAt': c.examOpensAt.toUtc().toIso8601String(),
        'slots': [
          for (final s in c.slots) {'hour': s.hour, 'label': s.label},
        ],
        'timeLimitMinutes': 30,
        'questionCount': 100,
        'feePerStudentPaise': c.feePerStudentPaise,
        'seats': c.seats,
        'seatsLeft': seatsLeft,
        'status': c.status.wire,
        'statusWords': c.statusWords,
        'canRegister': c.status == CompetitionStatus.registrationOpen,
        'myCount': myCount,
        'myPaidCount': myPaidCount,
        'myUnpaidCount': myCount - myPaidCount,
        'resultsReleasedAt': c.status == CompetitionStatus.resultsReleased
            ? c.examOpensAt.add(const Duration(days: 7)).toUtc().toIso8601String()
            : null,
        // The card's extra line, as the server sends it (AOS26 server #133).
        'registrationClosesAt':
            c.status == CompetitionStatus.registrationOpen ? c.examOpensAt.toUtc().toIso8601String() : null,
        'resultsDueAt':
            c.status == CompetitionStatus.resultsReleased ? null : c.resultsDueAt?.toUtc().toIso8601String(),
        'mySatCount': mySatCount ?? 0,
        'myBest': c.status == CompetitionStatus.resultsReleased ? myBest : null,
      };

  static Map<String, dynamic> registration(FakeRegistration r) => {
        'id': r.id,
        'studentId': r.studentId,
        'studentName': r.studentName,
        'rollNo': 'R-${r.studentId}',
        'level': r.level,
        'levelName': levelNameOf(r.level),
        'slot': r.slot,
        'slotLabel': slotLabel(r.slot),
        'paid': r.paid,
        'paidWords': r.paid ? 'Paid' : 'Not paid',
        'registeredAt': '2026-12-01T05:00:00.000Z',
      };

  static Map<String, dynamic> competitionEntries(
    Map<String, dynamic> competitionMap,
    List<FakeRegistration> mine, {
    String? unpaidNote,
  }) =>
      {
        'competition': competitionMap,
        'registrations': [for (final r in mine) registration(r)],
        'unpaidNote': unpaidNote,
      };

  static Map<String, dynamic> competitionResultRow(FakeRegistration r, FakeCompetitionResult? result) => {
        'registrationId': r.id,
        'studentId': r.studentId,
        'studentName': r.studentName,
        'rollNo': 'R-${r.studentId}',
        'level': r.level,
        'levelName': levelNameOf(r.level),
        'slot': r.slot,
        'slotLabel': slotLabel(r.slot),
        'score': result?.score,
        'outOf': result?.outOf ?? 100,
        'timeTakenSeconds': result?.timeTakenSeconds,
        'rankInLevel': result?.rankInLevel,
        'absent': result?.absent ?? true,
      };

  static Map<String, dynamic> competitionResults(
    Map<String, dynamic> competitionMap,
    List<Map<String, dynamic>> rows,
  ) {
    final satCount = rows.where((r) => r['absent'] != true).length;
    final ranks = [
      for (final r in rows)
        if (r['rankInLevel'] != null) (r['rankInLevel'] as num).toInt(),
    ];
    ranks.sort();
    return {
      'competition': competitionMap,
      'summary': {
        'totalEntries': rows.length,
        'satCount': satCount,
        'absentCount': rows.length - satCount,
        'topRank': ranks.isEmpty ? null : ranks.first,
      },
      'results': rows,
    };
  }

  static Map<String, dynamic> registerResult({
    required List<int> registrationIds,
    required bool free,
    required int totalPaise,
    String? unpaidNote,
  }) =>
      {
        'registrations': [for (final id in registrationIds) {'id': id, 'paid': free}],
        'count': registrationIds.length,
        'free': free,
        'totalPaise': totalPaise,
        'unpaidNote': unpaidNote,
      };

  static Map<String, dynamic> registerChoices(
    Map<String, dynamic> competitionMap,
    List<({Student student, bool registered})> students,
  ) =>
      {
        'competition': competitionMap,
        'students': [
          for (final item in students)
            {
              'id': item.student.id,
              'name': item.student.name,
              'rollNo': item.student.rollNo,
              'level': item.student.level,
              'levelName': item.student.levelName,
              'registered': item.registered,
            },
        ],
        'levelChoices': [
          for (final l in allLevels) {'value': l, 'words': levelNameOf(l)},
        ],
      };

  static Map<String, dynamic> payLink(int paymentId, String url, int amountPaise) => {
        'paymentId': paymentId,
        'url': url,
        'amountPaise': amountPaise,
      };

  /// A payment paid on Razorpay's checkout: options, and no page.
  static Map<String, dynamic> checkout(int paymentId, int amountPaise) => {
        'paymentId': paymentId,
        'url': null,
        'amountPaise': amountPaise,
        'checkout': {'key': 'rzp_test_x', 'order_id': 'order_$paymentId', 'amount': amountPaise, 'currency': 'INR'},
      };

  static Map<String, dynamic> payment({
    required int id,
    required int amountPaise,
    required int? competitionId,
    required PaymentState state,
    Map<String, dynamic>? payLink,
  }) =>
      {
        'id': id,
        'purpose': competitionId == null ? 'renew' : 'competition_fee',
        'amountPaise': amountPaise,
        'competitionId': competitionId,
        'state': state.wire,
        'stateWords': switch (state) {
          PaymentState.waiting => 'Waiting for payment',
          PaymentState.paid => 'Paid',
          PaymentState.needsLook => 'Paid. Markitech will check this payment and contact you.',
          _ => 'This payment was cancelled. Nothing was taken for it.',
        },
        'done': state != PaymentState.waiting,
        'paidAt': state == PaymentState.paid ? '2027-01-10T05:00:00.000Z' : null,
        'payLink': state == PaymentState.waiting ? payLink : null,
      };

  // ---- Assessments ---------------------------------------------------------

  static Map<String, dynamic> assessmentStudent(Student s) => {
        'id': s.id,
        'name': s.name,
        'rollNo': s.rollNo,
        'level': s.level,
        'levelName': s.levelName,
      };

  static Map<String, dynamic> assessmentForm({
    required int creditsLeft,
    required List<Student> students,
    required List<LevelMix> levels,
    String? suggestedName,
  }) =>
      {
        'creditsLeft': creditsLeft,
        'suggestedName': ?suggestedName,
        'defaults': {'timeLimitMinutes': 10, 'maxTimeLimitMinutes': 120},
        'students': [for (final s in students) assessmentStudent(s)],
        'levels': [
          for (final l in levels)
            {
              'level': l.level,
              'levelName': l.levelName,
              'types': l.types,
              'usualMix': l.usualMix.toJson(),
            },
        ],
        'levelChoices': [
          for (final l in allLevels) {'value': l, 'words': levelNameOf(l)},
        ],
      };

  static Map<String, dynamic> assessment(
    FakeAssessment a, {
    required List<Student> pickedStudents,
    required List<int> levels,
    bool full = false,
  }) =>
      {
        'id': a.id,
        'code': 'AST-${a.id}',
        'name': a.name,
        'status': a.status.wire,
        'statusWords': a.statusWords,
        'timeLimitMinutes': a.timeLimitMinutes,
        'levels': levels,
        'levelNames': [for (final l in levels) levelNameOf(l)],
        'endsAt': a.endsAt?.toUtc().toIso8601String(),
        'studentCount': a.studentIds.length,
        'tookCount': a.tookCount,
        'sentAt': a.status == AssessmentStatus.draft ? null : '2026-12-01T05:00:00.000Z',
        'closedAt': a.closedAt?.toUtc().toIso8601String(),
        'createdAt': '2026-12-01T04:00:00.000Z',
        if (full) ...{
          'countsByLevel': {for (final e in a.countsByLevel.entries) '${e.key}': e.value.toJson()},
          // The server sends no roll number here, only in the form.
          'students': [for (final s in pickedStudents) assessmentStudent(s)..remove('rollNo')],
        },
      };

  static Map<String, dynamic> sendResult(Map<String, dynamic> assessmentMap, int creditsHeld) => {
        'assessment': assessmentMap,
        'creditsHeld': creditsHeld,
        // Send goes in-app to every picked student (#98), so each one counts.
        'messages': {'sent': creditsHeld, 'failed': 0},
      };

  static Map<String, dynamic> assessmentResults(
    FakeAssessment t,
    List<Student> picked,
  ) {
    final took = picked.where((s) => t.results.containsKey(s.id)).toList();
    final levels = {for (final s in took) s.level}.toList()..sort();
    final groups = <Map<String, dynamic>>[];
    for (final l in levels) {
      final rows = took.where((s) => s.level == l).toList()
        ..sort((a, b) {
          final x = t.results[a.id]!, y = t.results[b.id]!;
          return y.score != x.score ? y.score - x.score : x.seconds - y.seconds;
        });
      groups.add({
        'level': l,
        'levelName': levelNameOf(l),
        'outOf': t.results[rows.first.id]!.outOf,
        'rows': [
          for (final (i, s) in rows.indexed)
            {
              'rank': i + 1,
              'rankWords': 'Rank ${i + 1} in ${levelNameOf(l)}',
              'attemptId': t.attemptIdFor(s.id),
              'studentId': s.id,
              'name': s.name,
              'rollNo': s.rollNo,
              'score': t.results[s.id]!.score,
              'outOf': t.results[s.id]!.outOf,
              'archived': s.archived,
              'marksWords': '${t.results[s.id]!.score}/${t.results[s.id]!.outOf}',
              'timeTakenSeconds': t.results[s.id]!.seconds,
            },
        ],
      });
    }
    final scores = [for (final s in took) t.results[s.id]!.score];
    final average = scores.isEmpty ? null : ((scores.reduce((a, b) => a + b) / scores.length) * 10).round() / 10;
    final outOfValues = {for (final s in took) t.results[s.id]!.outOf};
    final sharedOutOf = outOfValues.length == 1 && outOfValues.first > 0 ? outOfValues.first : null;
    final avgText = average == null
        ? null
        : (average == average.roundToDouble() ? average.toStringAsFixed(0) : average.toStringAsFixed(1));
    final averageWords = avgText == null ? null : (sharedOutOf != null ? '$avgText/$sharedOutOf' : avgText);

    Student? bestStudent;
    for (final s in took) {
      if (bestStudent == null || t.results[s.id]!.score > t.results[bestStudent.id]!.score) {
        bestStudent = s;
      }
    }
    final best = bestStudent == null ? null : t.results[bestStudent.id]!.score;
    final bestWords =
        bestStudent == null ? null : '${t.results[bestStudent.id]!.score}/${t.results[bestStudent.id]!.outOf}';

    final times = [for (final s in took) t.results[s.id]!.seconds];
    final averageTimeSeconds = times.isEmpty ? null : (times.reduce((a, b) => a + b) / times.length).round();

    return {
      'assessment': {
        'id': t.id,
        'name': t.name,
        'status': t.status.wire,
        'statusWords': t.statusWords,
        'endsAt': t.endsAt?.toUtc().toIso8601String(),
        'closedAt': t.closedAt?.toUtc().toIso8601String(),
        'timeLimitMinutes': t.timeLimitMinutes,
      },
      'took': took.length,
      'assigned': picked.length,
      'average': average,
      'averageWords': averageWords,
      'best': best,
      'bestWords': bestWords,
      'averageTimeSeconds': averageTimeSeconds,
      'levels': groups,
      'notTaken': [
        for (final s in picked)
          if (!t.results.containsKey(s.id))
            {
              'studentId': s.id,
              'name': s.name,
              'rollNo': s.rollNo,
              'levelName': s.levelName,
              'started': t.started.containsKey(s.id),
            },
      ],
    };
  }

  /// The server's words for each question type (backend words.js QUESTION_TYPE_WORDS).
  static const _typeWords = {'add_sub': 'Add / subtract', 'multiply': 'Multiply', 'divide': 'Divide'};

  /// GET /attempts/:id (#82, AD-22): the backend's attemptReview shape.
  /// outOf is the paper's length and byType lists only the types on the
  /// paper, in add_sub, multiply, divide order, as the server works them out.
  static Map<String, dynamic> attemptReview(FakeAttemptReview r) => {
        'attempt': {
          'id': r.id,
          'assessmentId': r.assessmentId,
          'assessmentName': r.assessmentName,
          'studentId': r.studentId,
          'studentName': r.studentName,
          'level': r.level,
          'levelName': levelNameOf(r.level),
          'autoSubmitted': r.autoSubmitted,
          'score': r.score,
          'outOf': r.questions.length,
          'accuracyPercent': r.accuracyPercent,
          'timeTakenSeconds': r.timeTakenSeconds,
          'rank': r.rank,
          'rankWords': r.rank == null ? null : 'Rank ${r.rank} in ${levelNameOf(r.level)}',
        },
        'byType': [
          for (final type in _typeWords.keys)
            if (r.questions.any((q) => q.type == type))
              {
                'type': type,
                'typeWords': _typeWords[type],
                'right': r.questions.where((q) => q.type == type && q.result == AttemptQuestionResult.right).length,
                'total': r.questions.where((q) => q.type == type).length,
              },
        ],
        'questions': [
          for (final q in r.questions)
            {
              'position': q.position,
              'type': q.type,
              'numbers': q.numbers,
              'rightAnswer': q.rightAnswer,
              'answerGiven': q.answerGiven,
              'result': q.result.wire,
              'timeTakenMs': q.timeTakenMs,
            },
        ],
      };
}
