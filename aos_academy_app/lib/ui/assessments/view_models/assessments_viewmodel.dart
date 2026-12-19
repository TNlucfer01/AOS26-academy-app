// AOS26: A-10 Assessments tab (ticket #16): drafts, running and closed.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class AssessmentsViewModel extends ChangeNotifier {
  AssessmentsViewModel({required AssessmentsRepository assessmentsRepository})
      : _assessments = assessmentsRepository {
    load = Command0<void>(_load)..execute();
    _assessments.addListener(_reload);
  }

  final AssessmentsRepository _assessments;

  late final Command0<void> load;

  List<Assessment>? _list;
  List<Assessment> get assessments => _list ?? const [];
  bool get loaded => _list != null;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  void _reload() => load.execute();

  Future<Result<void>> _load() async {
    final result = await _assessments.getAssessments();
    if (result case Ok(:final value)) {
      _list = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _assessments.removeListener(_reload);
    super.dispose();
  }
}
