// AOS26: A-10 Assessments tab (ticket #16): drafts, running and closed.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../domain/models/assessment.dart';
import '../../../domain/models/student.dart';
import '../../../utils/screen_loader.dart';
import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

class AssessmentsViewModel extends ChangeNotifier with SearchQuery {
  AssessmentsViewModel({required AssessmentsRepository assessmentsRepository})
      : _assessments = assessmentsRepository {
    load = ScreenLoader<AssessmentList>(
      _assessments.getAssessments,
      reloadOn: _assessments,
    );
  }

  final AssessmentsRepository _assessments;

  late final ScreenLoader<AssessmentList> load;

  List<Assessment> get allAssessments => load.value?.assessments ?? const [];

  /// The chips, as the server words and counts them (#137). The counts are
  /// for the whole academy, so they stay put while a chip filters.
  List<StatusChoice> get statusChoices => load.value?.statusChoices ?? AssessmentList.defaultChoices;

  /// The picked chip's status, or null for every assessment.
  String? get status => _status;
  String? _status;

  /// Picks a chip; picking it again shows every assessment.
  void chooseStatus(String value) {
    _status = _status == value ? null : value;
    notifyListeners();
  }

  List<Assessment> get assessments => [
        for (final a in allAssessments)
          if ((_status == null || a.status.wire == _status) && matchesNameQuery(a.name, searchQuery)) a,
      ];

  bool get loaded => load.loaded;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
