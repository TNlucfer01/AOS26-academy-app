// AOS26: A-10 Assessments tab (ticket #16): drafts, running and closed.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

class AssessmentsViewModel extends ChangeNotifier with SearchQuery {
  AssessmentsViewModel({required AssessmentsRepository assessmentsRepository})
      : _assessments = assessmentsRepository {
    load = ScreenLoader<List<Assessment>>(
      _assessments.getAssessments,
      reloadOn: _assessments,
    );
  }

  final AssessmentsRepository _assessments;

  late final ScreenLoader<List<Assessment>> load;

  List<Assessment> get allAssessments => load.value ?? const [];

  List<Assessment> get assessments => [
        for (final a in allAssessments)
          if (matchesNameQuery(a.name, searchQuery)) a,
      ];

  bool get loaded => load.loaded;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
