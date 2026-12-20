// AOS26: opens the Change level bottom sheet with an owned ChangeLevelViewModel.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/students/students_repository.dart';
import '../core/ui/owned_viewmodel.dart';
import 'view_models/change_level_viewmodel.dart';
import 'widgets/change_level_sheet.dart';

export 'widgets/change_level_sheet.dart' show levelChangedWords;

/// Opens the sheet. Returns how many students changed, or null if closed.
Future<int?> showChangeLevel(
  BuildContext context, {
  required List<int> studentIds,
  int? currentLevel,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => OwnedViewModel<ChangeLevelViewModel>(
      create: (c) => ChangeLevelViewModel(
        studentsRepository: c.read<StudentsRepository>(),
        studentIds: studentIds,
        currentLevel: currentLevel,
      ),
      builder: (vm) => ChangeLevelSheet(viewModel: vm),
    ),
  );
}
