// AOS26: opens the Change level bottom sheet with an owned ChangeLevelViewModel.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/students/students_repository.dart';
import '../core/ui/owned_viewmodel.dart';
import '../../utils/result.dart';
import '../core/ui/snackbar.dart';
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

/// Says how many students changed, with Undo that puts each one back on the
/// level they had before (#132). [oldLevels] maps a student id to that level.
void showLevelChanged(BuildContext context, int changed, Map<int, int> oldLevels) {
  final students = context.read<StudentsRepository>();
  final messenger = ScaffoldMessenger.of(context);
  final byLevel = <int, List<int>>{};
  oldLevels.forEach((id, level) => (byLevel[level] ??= []).add(id));
  showMessage(
    context,
    levelChangedWords(changed),
    onUndo: oldLevels.isEmpty
        ? null
        : () async {
            for (final e in byLevel.entries) {
              final r = await students.changeLevel(e.value..sort(), toLevel: e.key, reason: 'Undo');
              if (r is Failure<int>) {
                messenger.showSnackBar(const SnackBar(content: Text("Couldn't undo. Change the level again from the student page.")));
                return;
              }
            }
            messenger.showSnackBar(const SnackBar(content: Text('Level change undone.')));
          },
  );
}
