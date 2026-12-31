// AOS26: competitions and this academy's entries (ticket #13 onward). The
// screens listen and reload after a registration, payment or withdrawal.
// Competitions keep working with an expired plan (D-64).

import '../../../domain/models/competition.dart';
import '../../../domain/models/exam_day.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../academy_changes.dart';
import '../payments/payments_repository.dart';

class CompetitionsRepository extends AcademyRepository {
  CompetitionsRepository({
    required ApiClient apiClient,
    required PaymentsRepository paymentsRepository,
    required AcademyChanges changes,
  })  : _api = apiClient,
        _payments = paymentsRepository,
        super(changes, shows: const {Fact.entries});

  final ApiClient _api;
  final PaymentsRepository _payments;

  /// Open competitions, and later ones this academy has entries in.
  Future<Result<List<Competition>>> getCompetitions() => _api.getCompetitions();

  /// One competition with this academy's own registrations.
  Future<Result<CompetitionEntries>> getEntries(int competitionId) => _api.getCompetitionEntries(competitionId);

  /// While the exam is on: where each paid student is, slot by slot (AD-37).
  Future<Result<ExamDay>> getExamDay(int competitionId) => _api.getExamDay(competitionId);

  /// Released competition results for this academy.
  Future<Result<CompetitionResults>> getResults(int competitionId) => _api.getCompetitionResults(competitionId);

  /// The Register screen's students (#14), already registered ones marked.
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) =>
      _api.getStudentsToRegister(competitionId);

  /// Register students with their slots (#14). With no fee the families get
  /// a message at once. Listening screens reload.
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries) =>
      changing({Fact.entries, Fact.messages}, _api.registerStudents(competitionId, entries));

  /// Opens one payment link for these unpaid entries (#15).
  Future<Result<PayLink>> pay(int competitionId, List<int> registrationIds) =>
      _api.payEntries(competitionId, registrationIds);

  /// Creates a payment link and opens it over the app (#15).
  Future<Result<PayLink>> payAndOpen(int competitionId, List<int> registrationIds) =>
      _payments.openLinkOf(pay(competitionId, registrationIds));

  /// Moves an entry to another slot, until registration closes (#15).
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) =>
      changing({Fact.entries, Fact.messages}, _api.moveSlot(competitionId, registrationId, slot));

  /// Moves many entries to one slot, all of them or none. Returns how many moved.
  Future<Result<int>> moveSlots(int competitionId, List<int> registrationIds, int slot) =>
      changing({Fact.entries, Fact.messages}, _api.moveSlots(competitionId, registrationIds, slot));

  /// Withdraws an unpaid entry, until registration closes (#15). The server also
  /// cancels a payment that waits for it.
  Future<Result<void>> withdraw(int competitionId, int registrationId) =>
      changing({Fact.entries, Fact.plan}, _api.withdrawEntry(competitionId, registrationId));
}
