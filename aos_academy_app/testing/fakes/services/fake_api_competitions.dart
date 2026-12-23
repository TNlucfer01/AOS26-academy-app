// AOS26: competition, registration, and payment JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeCompetitions on _FakeApiBase {
  /// How many times the Competitions list was read (#115).
  int competitionsListCalls = 0;

  static final _entriesPath = RegExp(r'^/competitions/(\d+)/registrations$');
  static final _resultsPath = RegExp(r'^/competitions/(\d+)/results$');
  static final _entryPath = RegExp(r'^/competitions/(\d+)/registrations/(\d+)$');
  static final _studentsPath = RegExp(r'^/competitions/(\d+)/students$');
  static final _payPath = RegExp(r'^/competitions/(\d+)/pay$');
  static final _paymentPath = RegExp(r'^/payments/(\d+)$');

  /// Every registration sent (#14), in order.
  final List<({int competitionId, List<EntryRequest> entries})> registerCalls = [];

  /// Payments opened through Pay (and plan payments, #23, with no
  /// competition), by id: state is waiting until a test settles it with
  /// [settlePayment], like Razorpay's webhook.
  final Map<int, ({int academyId, int? competitionId, List<int> registrationIds, int amountPaise, PaymentState state})>
      payments = {};

  /// Set to make Pay answer like a server with no Razorpay keys.
  bool razorpayReady = true;

  /// What Razorpay's webhook does: the payment and its entries become paid.
  void settlePayment(int id, {PaymentState state = PaymentState.paid}) {
    final p = payments[id]!;
    payments[id] = (
      academyId: p.academyId,
      competitionId: p.competitionId,
      registrationIds: p.registrationIds,
      amountPaise: p.amountPaise,
      state: state,
    );
    if (state == PaymentState.paid) {
      for (final r in registrations.where((r) => p.registrationIds.contains(r.id))) {
        r.paid = true;
      }
    }
  }

  Map<String, dynamic> _competitionJson(FakeCompetition c, int academyId) {
    final all = registrations.where((r) => r.competitionId == c.id);
    final mine = all.where((r) => r.academyId == academyId);
    // Sat: a paid entry with a result that is not absent. Best: the lowest rank.
    final sat = [
      for (final r in mine.where((r) => r.paid))
        for (final res in competitionResults.where((x) => x.registrationId == r.id && !x.absent)) (r, res),
    ];
    final ranked = sat.where((e) => e.$2.rankInLevel != null).toList()
      ..sort((a, b) => a.$2.rankInLevel!.compareTo(b.$2.rankInLevel!));
    final best = ranked.firstOrNull;
    return WireFixtures.competition(
      c,
      seatsLeft: (c.seats - all.length).clamp(0, c.seats),
      myCount: mine.length,
      myPaidCount: mine.where((r) => r.paid).length,
      mySatCount: sat.length,
      myBest: best == null
          ? null
          : {
              'studentName': best.$1.studentName,
              'rank': best.$2.rankInLevel,
              'level': best.$1.level,
              'levelName': levelNameOf(best.$1.level),
            },
    );
  }

  http.Response _closed(String words) => _jsonError(409, ApiErrorCodes.closed, 'Registration has closed, so $words.');

  http.Response? _routeCompetitions(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/competitions') {
      competitionsListCalls++;
      final shown = competitions.where(
        (c) =>
            c.status == CompetitionStatus.registrationOpen ||
            registrations.any((r) => r.competitionId == c.id && r.academyId == a.id),
      );
      final open = shown.where((c) => c.status == CompetitionStatus.registrationOpen);
      final later = shown.where((c) => c.status != CompetitionStatus.registrationOpen);
      return _jsonOk({
        'competitions': [for (final c in [...open, ...later]) _competitionJson(c, a.id)],
      });
    }

    if (_resultsPath.firstMatch(path) case final m? when method == 'GET') {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such competition.');
      if (c.status != CompetitionStatus.resultsReleased) {
        return _jsonOk(WireFixtures.competitionResults(_competitionJson(c, a.id), const []));
      }
      final minePaid = [
        for (final r in registrations)
          if (r.competitionId == c.id && r.academyId == a.id && r.paid) r,
      ];
      final rows = [
        for (final r in minePaid)
          WireFixtures.competitionResultRow(
            r,
            competitionResults.where((res) => res.registrationId == r.id).firstOrNull,
          ),
      ]..sort((x, y) {
          final l = (x['level'] as int).compareTo(y['level'] as int);
          if (l != 0) return l;
          final rx = x['rankInLevel'] as int?;
          final ry = y['rankInLevel'] as int?;
          if (rx != null && ry != null) {
            final rc = rx.compareTo(ry);
            if (rc != 0) return rc;
          } else if (rx != null) {
            return -1;
          } else if (ry != null) {
            return 1;
          }
          return (x['studentName'] as String).toLowerCase().compareTo((y['studentName'] as String).toLowerCase());
        });
      return _jsonOk(WireFixtures.competitionResults(_competitionJson(c, a.id), rows));
    }

    if (_entriesPath.firstMatch(path) case final m?) {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such competition.');

      if (method == 'GET') {
        final mine = [
          for (final r in registrations)
            if (r.competitionId == c.id && r.academyId == a.id) r,
        ];
        return _jsonOk(
          WireFixtures.competitionEntries(
            _competitionJson(c, a.id),
            mine,
            unpaidNote: c.status == CompetitionStatus.registrationOpen && mine.any((r) => !r.paid)
                ? 'Unpaid entries are removed when the first slot opens.'
                : null,
          ),
        );
      }

      if (method == 'POST') {
        final rawEntries = ((body['registrations'] as List?) ?? const []).cast<Map<String, dynamic>>();
        final entries = [
          for (final e in rawEntries)
            (studentId: (e['studentId'] as num).toInt(), slot: (e['slot'] as num).toInt()),
        ];
        registerCalls.add((competitionId: competitionId, entries: entries));
        if (c.status != CompetitionStatus.registrationOpen) {
          return _jsonError(409, ApiErrorCodes.notOpen, 'Registration is not open for this competition.');
        }
        final left = c.seats - registrations.where((r) => r.competitionId == c.id).length;
        if (entries.length > left) {
          return _jsonError(
            409,
            ApiErrorCodes.seatsFull,
            left == 0
                ? 'No seats are left in this competition.'
                : 'Only ${left == 1 ? '1 seat' : '$left seats'} left. Untick some students to register the rest.',
            details: {'seatsLeft': left},
          );
        }
        final createdIds = <int>[];
        for (final e in entries) {
          final s = students.firstWhere((s) => s.academyId == a.id && s.student.id == e.studentId);
          final id = registrations.length + 1;
          final row = FakeRegistration(
            id: id,
            competitionId: c.id,
            academyId: a.id,
            studentId: s.student.id,
            studentName: s.student.name,
            level: s.student.level,
            slot: e.slot,
            paid: c.feePerStudentPaise == 0,
          );
          registrations.add(row);
          createdIds.add(row.id);
        }
        final free = c.feePerStudentPaise == 0;
        return _jsonOk(
          WireFixtures.registerResult(
            registrationIds: createdIds,
            free: free,
            totalPaise: free ? 0 : createdIds.length * c.feePerStudentPaise,
            unpaidNote: free ? null : 'Unpaid entries are removed when the first slot opens.',
          ),
        );
      }
    }

    if (_studentsPath.firstMatch(path) case final m? when method == 'GET') {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such competition.');
      return _jsonOk(
        WireFixtures.registerChoices(
          _competitionJson(c, a.id),
          [
            for (final s in students)
              if (s.academyId == a.id && s.student.status == StudentStatus.active)
                (
                  student: s.student,
                  registered: registrations.any((r) => r.competitionId == c.id && r.studentId == s.student.id),
                ),
          ],
        ),
      );
    }

    if (_payPath.firstMatch(path) case final m? when method == 'POST') {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such competition.');
      if (c.status != CompetitionStatus.registrationOpen) return _closed('entries can no longer be paid for');
      if (!razorpayReady) return _jsonError(503, ApiErrorCodes.razorpayNotSetUp, 'Online payment is not set up.');
      final registrationIds =
          ((body['registrationIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final own = registrations.where(
        (r) => r.competitionId == c.id && r.academyId == a.id && !r.paid && registrationIds.contains(r.id),
      );
      if (own.length != registrationIds.toSet().length) {
        return _jsonError(409, ApiErrorCodes.invalidRegistrations, 'Some registrations are already paid or invalid.');
      }
      final id = 500 + payments.length;
      final amount = c.feePerStudentPaise * registrationIds.length;
      payments[id] = (
        academyId: a.id,
        competitionId: c.id,
        registrationIds: registrationIds,
        amountPaise: amount,
        state: PaymentState.waiting,
      );
      return _jsonOk(WireFixtures.payLink(id, 'https://rzp.io/i/fake$id', amount));
    }

    if (_paymentPath.firstMatch(path) case final m? when method == 'GET') {
      final id = int.parse(m.group(1)!);
      final p = payments[id];
      if (p == null || p.academyId != a.id) return _jsonError(404, ApiErrorCodes.notFound, 'No such payment.');
      return _jsonOk({
        'payment': WireFixtures.payment(
          id: id,
          amountPaise: p.amountPaise,
          competitionId: p.competitionId,
          state: p.state,
        ),
      });
    }

    if (_entryPath.firstMatch(path) case final m?) {
      final competitionId = int.parse(m.group(1)!);
      final registrationId = int.parse(m.group(2)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      final r = registrations
          .where((x) => x.id == registrationId && x.competitionId == competitionId && x.academyId == a.id)
          .firstOrNull;
      if (c == null || r == null) return _jsonError(404, ApiErrorCodes.notFound, 'No such registration.');

      if (method == 'PUT') {
        if (c.status != CompetitionStatus.registrationOpen) return _closed("the slot can't be changed now");
        final slot = (body['slot'] as num?)?.toInt() ?? -1;
        if (slot < c.fromHour || slot >= c.toHour) {
          return _jsonError(400, ApiErrorCodes.invalidSlot, 'Choose a valid exam slot.', field: 'slot');
        }
        r.slot = slot;
        return _jsonOk(const {});
      }

      if (method == 'DELETE') {
        if (c.status != CompetitionStatus.registrationOpen) return _closed("entries can't be withdrawn now");
        if (r.paid) return _jsonError(409, ApiErrorCodes.alreadyPaid, 'Paid registrations cannot be withdrawn.');
        registrations.remove(r);
        return _jsonOk(const {});
      }
    }

    return null;
  }
}
