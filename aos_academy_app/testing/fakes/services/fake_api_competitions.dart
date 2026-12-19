// AOS26: competition, registration, and payment handlers for FakeApiClient.

part of 'fake_api_client.dart';

mixin _FakeCompetitions on _FakeApiBase {
  // ---- Competitions (#13). No plan check: they work with an expired plan (D-64).

  Competition _competition(FakeCompetition c, int academyId) {
    final all = registrations.where((r) => r.competitionId == c.id);
    final mine = all.where((r) => r.academyId == academyId);
    return Competition(
      id: c.id,
      name: c.name,
      examOpensAt: c.examOpensAt,
      slots: c.slots,
      feePerStudentPaise: c.feePerStudentPaise,
      seats: c.seats,
      seatsLeft: (c.seats - all.length).clamp(0, c.seats),
      status: c.status,
      statusWords: c.statusWords,
      canRegister: c.status == 'registration_open',
      myCount: mine.length,
      myPaidCount: mine.where((r) => r.paid).length,
    );
  }

  @override
  Future<Result<List<Competition>>> getCompetitions() async {
    switch (signedIn()) {
      case Ok(:final value):
        final shown = competitions.where(
          (c) =>
              c.status == 'registration_open' ||
              registrations.any((r) => r.competitionId == c.id && r.academyId == value.id),
        );
        final open = shown.where((c) => c.status == 'registration_open');
        final later = shown.where((c) => c.status != 'registration_open');
        return Result.ok([for (final c in [...open, ...later]) _competition(c, value.id)]);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<CompetitionEntries>> getCompetitionEntries(int competitionId) async {
    switch (signedIn()) {
      case Ok(:final value):
        final c = competitions.where((c) => c.id == competitionId).firstOrNull;
        if (c == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
        }
        final mine = [
          for (final r in registrations)
            if (r.competitionId == c.id && r.academyId == value.id) r.toModel(),
        ];
        return Result.ok(CompetitionEntries(
          competition: _competition(c, value.id),
          registrations: mine,
          unpaidNote: c.status == 'registration_open' && mine.any((r) => !r.paid)
              ? 'Unpaid entries are removed when the first slot opens.'
              : null,
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) async {
    switch (signedIn()) {
      case Ok(:final value):
        final c = competitions.where((c) => c.id == competitionId).firstOrNull;
        if (c == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
        }
        return Result.ok(RegisterChoices(
          competition: _competition(c, value.id),
          students: [
            for (final s in students)
              if (s.academyId == value.id && !s.student.waitingApproval)
                StudentToRegister(
                  id: s.student.id,
                  name: s.student.name,
                  rollNo: s.student.rollNo,
                  level: s.student.level,
                  levelName: s.student.levelName,
                  registered: registrations.any((r) => r.competitionId == c.id && r.studentId == s.student.id),
                ),
          ],
          levelChoices: [for (final l in allLevels) LevelChoice(value: l, words: levelNameOf(l))],
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  /// Every registration sent (#14), in order.
  final List<({int competitionId, List<EntryRequest> entries})> registerCalls = [];

  @override
  Future<Result<RegisterResult>> registerStudents(int competitionId, List<EntryRequest> entries) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final c = competitions.where((c) => c.id == competitionId).firstOrNull;
    if (c == null) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
    }
    registerCalls.add((competitionId: competitionId, entries: entries));
    if (c.status != 'registration_open') {
      return const Result.failure(
        ApiException(status: 409, code: 'NOT_OPEN', message: 'Registration is not open for this competition.'),
      );
    }
    final left = c.seats - registrations.where((r) => r.competitionId == c.id).length;
    if (entries.length > left) {
      return Result.failure(ApiException(
        status: 409,
        code: ApiErrorCodes.seatsFull,
        message: left == 0
            ? 'No seats are left in this competition.'
            : 'Only ${left == 1 ? '1 seat' : '$left seats'} left. Untick some students to register the rest.',
        details: {'seatsLeft': left},
      ));
    }
    final ids = <int>[];
    for (final e in entries) {
      final s = students.firstWhere((s) => s.academyId == a.id && s.student.id == e.studentId);
      final id = registrations.length + 1;
      registrations.add(FakeRegistration(
        id: id,
        competitionId: c.id,
        academyId: a.id,
        studentId: s.student.id,
        studentName: s.student.name,
        level: s.student.level,
        slot: e.slot,
        paid: c.feePerStudentPaise == 0,
      ));
      ids.add(id);
    }
    final free = c.feePerStudentPaise == 0;
    return Result.ok(RegisterResult(
      registrationIds: ids,
      free: free,
      totalPaise: free ? 0 : ids.length * c.feePerStudentPaise,
      unpaidNote: free ? null : 'Unpaid entries are removed when the first slot opens.',
    ));
  }

  // ---- Pay, move slot, withdraw (#15) --------------------------------------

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

  ApiException _closed(String words) =>
      ApiException(status: 409, code: 'CLOSED', message: 'Registration has closed, so $words.');

  @override
  Future<Result<PayLink>> payEntries(int competitionId, List<int> registrationIds) async {
    final FakeAcademy a;
    switch (signedIn()) {
      case Ok(:final value):
        a = value;
      case Failure(:final error):
        return Result.failure(error);
    }
    final c = competitions.where((c) => c.id == competitionId).firstOrNull;
    if (c == null) {
      return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such competition.'));
    }
    if (c.status != 'registration_open') return Result.failure(_closed('entries can no longer be paid for'));
    if (!razorpayReady) {
      return const Result.failure(
        ApiException(status: 503, code: 'RAZORPAY_NOT_SET_UP', message: 'Online payment is not set up.'),
      );
    }
    final own = registrations.where(
      (r) => r.competitionId == c.id && r.academyId == a.id && !r.paid && registrationIds.contains(r.id),
    );
    if (own.length != registrationIds.toSet().length) {
      return const Result.failure(ApiException(
        status: 409,
        code: 'INVALID_REGISTRATIONS',
        message: 'Some registrations are already paid or invalid.',
      ));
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
    return Result.ok(PayLink(paymentId: id, url: Uri.parse('https://rzp.io/i/fake$id'), amountPaise: amount));
  }

  @override
  Future<Result<AcademyPayment>> getPayment(int id) async {
    switch (signedIn()) {
      case Ok(:final value):
        final p = payments[id];
        if (p == null || p.academyId != value.id) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such payment.'));
        }
        return Result.ok(AcademyPayment(
          id: id,
          amountPaise: p.amountPaise,
          competitionId: p.competitionId,
          state: p.state,
          stateWords: const {
            'waiting': 'Waiting for payment',
            'paid': 'Paid',
            'needs_look': 'Paid. Markitech will check this payment and contact you.',
            'failed': 'This payment was cancelled. Nothing was taken for it.',
          }[p.state]!,
          done: p.state != 'waiting',
        ));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  Result<(FakeCompetition, FakeRegistration)> _ownEntry(int competitionId, int registrationId) {
    switch (signedIn()) {
      case Ok(:final value):
        final c = competitions.where((c) => c.id == competitionId).firstOrNull;
        final r = registrations
            .where((r) => r.id == registrationId && r.competitionId == competitionId && r.academyId == value.id)
            .firstOrNull;
        if (c == null || r == null) {
          return const Result.failure(ApiException(status: 404, code: 'NOT_FOUND', message: 'No such registration.'));
        }
        return Result.ok((c, r));
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) async {
    switch (_ownEntry(competitionId, registrationId)) {
      case Ok(value: (final c, final r)):
        if (c.status != 'registration_open') return Result.failure(_closed("the slot can't be changed now"));
        if (slot < c.fromHour || slot >= c.toHour) {
          return const Result.failure(
            ApiException(status: 400, code: 'INVALID_SLOT', message: 'Choose a valid exam slot.', field: 'slot'),
          );
        }
        r.slot = slot;
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  @override
  Future<Result<void>> withdrawEntry(int competitionId, int registrationId) async {
    switch (_ownEntry(competitionId, registrationId)) {
      case Ok(value: (final c, final r)):
        if (c.status != 'registration_open') return Result.failure(_closed("entries can't be withdrawn now"));
        if (r.paid) {
          return const Result.failure(
            ApiException(status: 409, code: 'ALREADY_PAID', message: 'Paid registrations cannot be withdrawn.'),
          );
        }
        registrations.remove(r);
        return const Result.ok(null);
      case Failure(:final error):
        return Result.failure(error);
    }
  }
}
