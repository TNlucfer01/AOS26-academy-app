// AOS26: the academy's assessments (ticket #16 onward). The Assessments tab
// and Home listen, and reload after a draft is saved or an assessment sent.

import 'package:flutter/foundation.dart';

import '../../../domain/models/assessment.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../utils/result.dart';

abstract class AssessmentsRepository extends ChangeNotifier {
  /// Drafts, running and closed.
  Future<Result<List<Assessment>>> getAssessments();

  /// Credits left, active students and each level's usual mix.
  Future<Result<AssessmentForm>> getForm();

  /// One assessment, with its students and counts per level.
  Future<Result<Assessment>> getAssessment(int id);

  /// Save as draft: new when [id] is null.
  Future<Result<Assessment>> saveDraft(AssessmentDraft draft, {int? id});

  /// Send a saved draft (#17): holds credits, copies questions, messages parents.
  Future<Result<SendResult>> send(int id);

  /// Results by level, and who hasn't taken it (#18).
  Future<Result<AssessmentResults>> getResults(int id);

  /// One hardest question's wrong students and their answers (#83).
  Future<Result<HardestQuestionDetail>> getHardestQuestion(int id, int level, int position);

  /// Messages the parents of those who haven't taken it. Returns how many.
  Future<Result<int>> remind(int id);

  /// Close early (#19): students who never started get their credit back.
  Future<Result<CloseResult>> close(int id);

  /// Moves the end time of a running assessment (#19).
  Future<Result<Assessment>> moveEnd(int id, DateTime endsAt);

  /// Active students eligible to be added after Send (#20), with credits left.
  Future<Result<AddChoices>> getAddChoices(int id);

  /// Adds students after Send (#20): a credit held each. Returns how many.
  Future<Result<int>> addStudents(int id, List<int> studentIds);

  /// Removes a student who hasn't started (#20). Returns the credits back.
  Future<Result<int>> removeStudent(int id, int studentId);

  /// One attempt question by question (#82).
  Future<Result<AttemptReview>> getAttemptReview(int attemptId);
}
