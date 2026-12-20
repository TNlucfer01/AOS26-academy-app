// AOS26: competitions and this academy's entries (ticket #13 onward). The
// screens listen and reload after a registration, payment or withdrawal.
// Competitions keep working with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../domain/models/competition.dart';
import '../../../domain/models/payment.dart';
import '../../../utils/result.dart';

abstract class CompetitionsRepository extends ChangeNotifier {
  /// Open competitions, and later ones this academy has entries in.
  Future<Result<List<Competition>>> getCompetitions();

  /// One competition with this academy's own registrations.
  Future<Result<CompetitionEntries>> getEntries(int competitionId);

  /// Released competition results for this academy.
  Future<Result<CompetitionResults>> getResults(int competitionId);

  /// The Register screen's students (#14), already registered ones marked.
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId);

  /// Register students with their slots (#14). Listening screens reload.
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries);

  /// Opens one payment link for these unpaid entries (#15).
  Future<Result<PayLink>> pay(int competitionId, List<int> registrationIds);

  /// Creates a payment link and opens it over the app (#15).
  Future<Result<PayLink>> payAndOpen(int competitionId, List<int> registrationIds);

  /// Moves an entry to another slot, until registration closes (#15).
  Future<Result<void>> moveSlot(int competitionId, int registrationId, int slot);

  /// Withdraws an unpaid entry, until registration closes (#15).
  Future<Result<void>> withdraw(int competitionId, int registrationId);

  /// Reads one payment until the server settles it (#15). Listening screens
  /// reload when a payment finishes (competition entries and the plan).
  Future<Result<AcademyPayment>> getPayment(int id);

  /// Keeps a payment's Razorpay link while the app runs, so the Waiting
  /// screen can open it again (A-17 · Payment cancelled). Plan payments
  /// (renew, change package, add-ons) are kept here too.
  void rememberPaymentLink(int paymentId, Uri url);

  /// True when this payment's link was opened since the app started.
  bool canReopenPaymentLink(int paymentId);

  /// Opens this payment's link over the app again.
  Future<Result<void>> reopenPaymentLink(int paymentId);
}
