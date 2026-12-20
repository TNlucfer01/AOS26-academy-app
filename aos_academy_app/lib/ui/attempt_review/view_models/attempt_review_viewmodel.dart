// AOS26: A-18 Attempt review (AD-22, #82): one attempt question by question,
// with All / Wrong / Skipped filter chips.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

enum AttemptQuestionFilter { all, wrong, skipped }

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
  int get wrongCount => allQuestions.where((q) => q.status == AttemptQuestionStatus.wrong).length;
  int get skippedCount => allQuestions.where((q) => q.status == AttemptQuestionStatus.skipped).length;

  List<AttemptQuestion> get questions => switch (_filter) {
        AttemptQuestionFilter.all => allQuestions,
        AttemptQuestionFilter.wrong => allQuestions.where((q) => q.status == AttemptQuestionStatus.wrong).toList(),
        AttemptQuestionFilter.skipped => allQuestions.where((q) => q.status == AttemptQuestionStatus.skipped).toList(),
      };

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
