// AOS26: A-18 Attempt review (AD-22, #82): one attempt question by question,
// with All / Wrong / Skipped filter chips and the slowest 3 marked.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

enum AttemptQuestionFilter { all, wrong, skipped }

/// How many questions get the (slow) mark (AD-22).
const slowMarkCount = 3;

class AttemptReviewViewModel extends ChangeNotifier {
  AttemptReviewViewModel({
    required AssessmentsRepository assessmentsRepository,
    required this.attemptId,
  }) : _assessments = assessmentsRepository {
    load = ScreenLoader<AttemptReview>(() => _assessments.getAttemptReview(attemptId));
  }

  final AssessmentsRepository _assessments;
  final int attemptId;

  late final ScreenLoader<AttemptReview> load;

  AttemptQuestionFilter _filter = AttemptQuestionFilter.all;
  AttemptQuestionFilter get filter => _filter;

  AttemptReview? get review => load.value;
  String? get loadError => load.errorMessage;

  List<AttemptQuestion> get allQuestions => review?.questions ?? const [];

  int get allCount => allQuestions.length;
  int get wrongCount => allQuestions.where((q) => q.result == AttemptQuestionResult.wrong).length;
  int get skippedCount => allQuestions.where((q) => q.result == AttemptQuestionResult.skipped).length;

  List<AttemptQuestion> get questions => switch (_filter) {
        AttemptQuestionFilter.all => allQuestions,
        AttemptQuestionFilter.wrong => allQuestions.where((q) => q.result == AttemptQuestionResult.wrong).toList(),
        AttemptQuestionFilter.skipped => allQuestions.where((q) => q.result == AttemptQuestionResult.skipped).toList(),
      };

  AttemptReview? _slowFor;
  Set<int> _slow = const {};

  /// Positions of the 3 slowest questions. Only questions with a time count;
  /// on a tie the earlier question wins. Worked out once per loaded review.
  Set<int> get slowPositions {
    final r = review;
    if (r == null) return const {};
    if (!identical(r, _slowFor)) {
      final timed = r.questions.where((q) => (q.timeTakenMs ?? 0) > 0).toList()
        ..sort((a, b) {
          final byTime = b.timeTakenMs!.compareTo(a.timeTakenMs!);
          return byTime != 0 ? byTime : a.position.compareTo(b.position);
        });
      _slow = {for (final q in timed.take(slowMarkCount)) q.position};
      _slowFor = r;
    }
    return _slow;
  }

  bool isSlow(AttemptQuestion q) => slowPositions.contains(q.position);

  void chooseFilter(AttemptQuestionFilter next) {
    if (next == _filter) return;
    _filter = next;
    notifyListeners();
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
