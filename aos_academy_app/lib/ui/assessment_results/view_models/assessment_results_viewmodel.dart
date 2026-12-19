// AOS26: A-12 Assessment results (ticket #18): grouped by level, sorted by
// marks, with Rank in Level N; tapping a row opens the student page. Not
// taken yet at the bottom, with one Remind. Students see their marks on
// submit, so there is no release step.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class AssessmentResultsViewModel extends ChangeNotifier {
  AssessmentResultsViewModel({required AssessmentsRepository assessmentsRepository, required this.assessmentId})
      : _assessments = assessmentsRepository {
    load = Command0<void>(_load)..execute();
    remind = Command0<int>(() => _assessments.remind(assessmentId));
  }

  final AssessmentsRepository _assessments;
  final int assessmentId;

  late final Command0<void> load;

  /// Messages the parents of those who haven't taken it.
  late final Command0<int> remind;

  AssessmentResults? _results;
  AssessmentResults? get results => _results;

  String? errorOf(Command<Object?> command) => switch (command.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  Future<Result<void>> _load() async {
    final result = await _assessments.getResults(assessmentId);
    if (result case Ok(:final value)) {
      _results = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }
}
