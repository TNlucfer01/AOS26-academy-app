// AOS26: competition, registration, and payment JSON routes for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeCompetitions on _FakeApiBase {
  static final _entriesPath = RegExp(r'^/competitions/(\d+)/registrations$');
  static final _entryPath = RegExp(r'^/competitions/(\d+)/registrations/(\d+)$');
  static final _studentsPath = RegExp(r'^/competitions/(\d+)/students$');
  static final _payPath = RegExp(r'^/competitions/(\d+)/pay$');
  static final _paymentPath = RegExp(r'^/payments/(\d+)$');

  /// Every registration sent (#14), in order.
  final List<({int competitionId, List<EntryRequest> entries})> registerCalls = [];

  /// Payments opened through Pay, by id: state is waiting until a test
  /// settles it with [settlePayment], like Razorpay's webhook.
  final Map<int, ({int academyId, int competitionId, List<int> registrationIds, int amountPaise, String state})>
      payments = {};

  /// Set to make Pay answer like a server with no Razorpay keys.
  bool razorpayReady = true;

  /// What Razorpay's webhook does: the payment and its entries become paid.
  void settlePayment(int id, {String state = 'paid'}) {
    final p = payments[id]!;
    payments[id] = (
      academyId: p.academyId,
      competitionId: p.competitionId,
      registrationIds: p.registrationIds,
      amountPaise: p.amountPaise,
      state: state,
    );
    if (state == 'paid') {
      for (final r in registrations.where((r) => p.registrationIds.contains(r.id))) {
        r.paid = true;
      }
    }
  }

  Map<String, dynamic> _competitionJson(FakeCompetition c, int academyId) {
    final all = registrations.where((r) => r.competitionId == c.id);
    final mine = all.where((r) => r.academyId == academyId);
    return {
      'id': c.id,
      'name': c.name,
      'examOpensAt': c.examOpensAt.toUtc().toIso8601String(),
      'slots': [
        for (final s in c.slots) {'hour': s.hour, 'label': s.label},
      ],
      'feePerStudentPaise': c.feePerStudentPaise,
      'seats': c.seats,
      'seatsLeft': (c.seats - all.length).clamp(0, c.seats),
      'status': c.status,
      'statusWords': c.statusWords,
      'canRegister': c.status == 'registration_open',
      'myCount': mine.length,
      'myPaidCount': mine.where((r) => r.paid).length,
    };
  }

  Map<String, dynamic> _registrationJson(FakeRegistration r) => {
        'id': r.id,
        'studentId': r.studentId,
        'studentName': r.studentName,
        'rollNo': 'R-${r.studentId}',
        'levelName': levelNameOf(r.level),
        'slot': r.slot,
        'slotLabel': slotLabel(r.slot),
        'paid': r.paid,
        'paidWords': r.paid ? 'Paid' : 'Not paid',
      };

  http.Response _closed(String words) => _jsonError(409, 'CLOSED', 'Registration has closed, so $words.');

  http.Response? _routeCompetitions(String method, String path, Map<String, dynamic> body, FakeAcademy a) {
    if (method == 'GET' && path == '/competitions') {
      final shown = competitions.where(
        (c) =>
            c.status == 'registration_open' ||
            registrations.any((r) => r.competitionId == c.id && r.academyId == a.id),
      );
      final open = shown.where((c) => c.status == 'registration_open');
      final later = shown.where((c) => c.status != 'registration_open');
      return _jsonOk({
        'competitions': [for (final c in [...open, ...later]) _competitionJson(c, a.id)],
      });
    }

    if (_entriesPath.firstMatch(path) case final m?) {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, 'NOT_FOUND', 'No such competition.');

      if (method == 'GET') {
        final mine = [
          for (final r in registrations)
            if (r.competitionId == c.id && r.academyId == a.id) r,
        ];
        return _jsonOk({
          'competition': _competitionJson(c, a.id),
          'registrations': [for (final r in mine) _registrationJson(r)],
          'unpaidNote': c.status == 'registration_open' && mine.any((r) => !r.paid)
              ? 'Unpaid entries are removed when the first slot opens.'
              : null,
        });
      }

      if (method == 'POST') {
        final rawEntries = ((body['registrations'] as List?) ?? const []).cast<Map<String, dynamic>>();
        final entries = [
          for (final e in rawEntries)
            (studentId: (e['studentId'] as num).toInt(), slot: (e['slot'] as num).toInt()),
        ];
        registerCalls.add((competitionId: competitionId, entries: entries));
        if (c.status != 'registration_open') {
          return _jsonError(409, 'NOT_OPEN', 'Registration is not open for this competition.');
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
        final created = <Map<String, dynamic>>[];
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
          created.add({'id': row.id});
        }
        final free = c.feePerStudentPaise == 0;
        return _jsonOk({
          'registrations': created,
          'free': free,
          'totalPaise': free ? 0 : created.length * c.feePerStudentPaise,
          'unpaidNote': free ? null : 'Unpaid entries are removed when the first slot opens.',
        });
      }
    }

    if (_studentsPath.firstMatch(path) case final m? when method == 'GET') {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, 'NOT_FOUND', 'No such competition.');
      return _jsonOk({
        'competition': _competitionJson(c, a.id),
        'students': [
          for (final s in students)
            if (s.academyId == a.id && !s.student.waitingApproval)
              {
                'id': s.student.id,
                'name': s.student.name,
                'rollNo': s.student.rollNo,
                'level': s.student.level,
                'levelName': s.student.levelName,
                'registered': registrations.any((r) => r.competitionId == c.id && r.studentId == s.student.id),
              },
        ],
        'levelChoices': [
          for (final l in allLevels) {'value': l, 'words': levelNameOf(l)},
        ],
      });
    }

    if (_payPath.firstMatch(path) case final m? when method == 'POST') {
      final competitionId = int.parse(m.group(1)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      if (c == null) return _jsonError(404, 'NOT_FOUND', 'No such competition.');
      if (c.status != 'registration_open') return _closed('entries can no longer be paid for');
      if (!razorpayReady) return _jsonError(503, 'RAZORPAY_NOT_SET_UP', 'Online payment is not set up.');
      final registrationIds =
          ((body['registrationIds'] as List?) ?? const []).cast<num>().map((n) => n.toInt()).toList();
      final own = registrations.where(
        (r) => r.competitionId == c.id && r.academyId == a.id && !r.paid && registrationIds.contains(r.id),
      );
      if (own.length != registrationIds.toSet().length) {
        return _jsonError(409, 'INVALID_REGISTRATIONS', 'Some registrations are already paid or invalid.');
      }
      final id = 500 + payments.length;
      final amount = c.feePerStudentPaise * registrationIds.length;
      payments[id] = (
        academyId: a.id,
        competitionId: c.id,
        registrationIds: registrationIds,
        amountPaise: amount,
        state: 'waiting',
      );
      return _jsonOk({'paymentId': id, 'url': 'https://rzp.io/i/fake$id', 'amountPaise': amount});
    }

    if (_paymentPath.firstMatch(path) case final m? when method == 'GET') {
      final id = int.parse(m.group(1)!);
      final p = payments[id];
      if (p == null || p.academyId != a.id) return _jsonError(404, 'NOT_FOUND', 'No such payment.');
      return _jsonOk({
        'payment': {
          'id': id,
          'amountPaise': p.amountPaise,
          'competitionId': p.competitionId,
          'state': p.state,
          'stateWords': const {
            'waiting': 'Waiting for payment',
            'paid': 'Paid',
            'needs_look': 'Paid. Markitech will check this payment and contact you.',
            'failed': 'This payment was cancelled. Nothing was taken for it.',
          }[p.state]!,
          'done': p.state != 'waiting',
        },
      });
    }

    if (_entryPath.firstMatch(path) case final m?) {
      final competitionId = int.parse(m.group(1)!);
      final registrationId = int.parse(m.group(2)!);
      final c = competitions.where((x) => x.id == competitionId).firstOrNull;
      final r = registrations
          .where((x) => x.id == registrationId && x.competitionId == competitionId && x.academyId == a.id)
          .firstOrNull;
      if (c == null || r == null) return _jsonError(404, 'NOT_FOUND', 'No such registration.');

      if (method == 'PUT') {
        if (c.status != 'registration_open') return _closed("the slot can't be changed now");
        final slot = (body['slot'] as num?)?.toInt() ?? -1;
        if (slot < c.fromHour || slot >= c.toHour) {
          return _jsonError(400, 'INVALID_SLOT', 'Choose a valid exam slot.', field: 'slot');
        }
        r.slot = slot;
        return _jsonOk(const {});
      }

      if (method == 'DELETE') {
        if (c.status != 'registration_open') return _closed("entries can't be withdrawn now");
        if (r.paid) return _jsonError(409, 'ALREADY_PAID', 'Paid registrations cannot be withdrawn.');
        registrations.remove(r);
        return _jsonOk(const {});
      }
    }

    return null;
  }
}
