// AOS26: CompetitionsRepository on the backend's academy routes.

import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../../services/api/api_exception.dart';
import '../../services/external_link_service.dart';
import '../notify_on_ok.dart';
import 'competitions_repository.dart';

class CompetitionsRepositoryRemote extends CompetitionsRepository with NotifyOnOk {
  CompetitionsRepositoryRemote({required ApiClient apiClient, required this._links}) : _api = apiClient;

  final ApiClient _api;
  final ExternalLinkService _links;

  /// Links opened since the app started, by payment id. Not saved: after a
  /// restart the Waiting screen keeps checking, without Open link again.
  final Map<int, Uri> _paymentLinks = {};

  @override
  Future<Result<List<Competition>>> getCompetitions() => _api.getCompetitions();

  @override
  Future<Result<CompetitionEntries>> getEntries(int competitionId) => _api.getCompetitionEntries(competitionId);

  @override
  Future<Result<CompetitionResults>> getResults(int competitionId) => _api.getCompetitionResults(competitionId);

  @override
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId) =>
      _api.getStudentsToRegister(competitionId);

  @override
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries) =>
      notifyOnOk(_api.registerStudents(competitionId, entries));

  @override
  Future<Result<PayLink>> pay(int competitionId, List<int> registrationIds) =>
      _api.payEntries(competitionId, registrationIds);

  @override
  Future<Result<PayLink>> payAndOpen(int competitionId, List<int> registrationIds) async {
    final result = await pay(competitionId, registrationIds);
    if (result case Ok(:final value)) {
      rememberPaymentLink(value.paymentId, value.url);
      final opened = await _links.openOverApp(value.url);
      if (!opened) {
        return const Result.failure(
          ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
        );
      }
    }
    return result;
  }

  @override
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot) =>
      notifyOnOk(_api.moveSlot(competitionId, registrationId, slot));

  @override
  Future<Result<void>> withdraw(int competitionId, int registrationId) =>
      notifyOnOk(_api.withdrawEntry(competitionId, registrationId));

  @override
  void rememberPaymentLink(int paymentId, Uri url) => _paymentLinks[paymentId] = url;

  @override
  bool canReopenPaymentLink(int paymentId) => _paymentLinks.containsKey(paymentId);

  @override
  Future<Result<void>> reopenPaymentLink(int paymentId) async {
    final url = _paymentLinks[paymentId];
    if (url != null && await _links.openOverApp(url)) return const Result.ok(null);
    return const Result.failure(
      ApiException(status: 0, code: 'LINK_NOT_OPENED', message: "The payment page didn't open. Please try again."),
    );
  }

  @override
  Future<Result<AcademyPayment>> getPayment(int id) async {
    final result = await _api.getPayment(id);
    // Any payment that finishes reloads its listeners: competition entries,
    // and the plan (PlanRepositoryRemote listens here).
    if (result case Ok(:final value) when value.done) {
      notifyListeners();
    }
    return result;
  }
}
