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
}
