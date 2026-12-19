// AOS26: competitions and this academy's entries (ticket #13 onward). The
// screens listen and reload after a registration, payment or withdrawal.
// Competitions keep working with an expired plan (D-64).

import 'package:flutter/foundation.dart';

import '../../../domain/models/competition.dart';
import '../../../utils/result.dart';

abstract class CompetitionsRepository extends ChangeNotifier {
  /// Open competitions, and later ones this academy has entries in.
  Future<Result<List<Competition>>> getCompetitions();

  /// One competition with this academy's own registrations.
  Future<Result<CompetitionEntries>> getEntries(int competitionId);

  /// The Register screen's students (#14), already registered ones marked.
  Future<Result<RegisterChoices>> getStudentsToRegister(int competitionId);

  /// Register students with their slots (#14). Listening screens reload.
  Future<Result<RegisterResult>> register(int competitionId, List<EntryRequest> entries);
}
