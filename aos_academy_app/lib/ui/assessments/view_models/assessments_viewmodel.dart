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

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  List<Assessment> get allAssessments => load.value ?? const [];

  List<Assessment> get assessments {
    final all = allAssessments;
    final needle = _searchQuery.trim().toLowerCase();
    if (needle.isEmpty) return all;
    return all.where((a) => a.name.toLowerCase().contains(needle)).toList(growable: false);
  }

  bool get loaded => load.loaded;

  String? get loadError => load.errorMessage;

  void search(String text) {
    if (text == _searchQuery) return;
    _searchQuery = text;
    notifyListeners();
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
