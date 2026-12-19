// AOS26: A-10 Assessments tab (ticket #16): drafts, running and closed.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../domain/models/assessment.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class AssessmentsViewModel extends ChangeNotifier {
  AssessmentsViewModel({required AssessmentsRepository assessmentsRepository})
      : _assessments = assessmentsRepository {
    load = ScreenLoader<List<Assessment>>(
      _assessments.getAssessments,
      reloadOn: _assessments,
    );
  }

  final AssessmentsRepository _assessments;

  late final ScreenLoader<List<Assessment>> load;

  List<Assessment> get assessments => load.value ?? const [];
  bool get loaded => load.loaded;

  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
