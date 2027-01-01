// AOS26: changes the level of students: opens the Change level bottom sheet,
// then says how it went, with Undo (#132).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/students/students_repository.dart';
import '../../domain/models/student.dart';
import '../../utils/text.dart';
import '../core/ui/owned_viewmodel.dart';
import '../core/ui/snackbar.dart';
import 'view_models/change_level_viewmodel.dart';
import 'widgets/change_level_sheet.dart';

/// Changes the level of [students]. True when it was saved, false when closed.
Future<bool> showChangeLevel(BuildContext context, List<Student> students) async {
  final repository = context.read<StudentsRepository>();
  final messenger = ScaffoldMessenger.of(context);
  final changed = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => OwnedViewModel<ChangeLevelViewModel>(
      create: (_) => ChangeLevelViewModel(studentsRepository: repository, students: students),
      builder: (vm) => ChangeLevelSheet(viewModel: vm),
    ),
  );
  if (changed == null || !context.mounted) return false;
  showMessage(
    context,
    levelChangedWords(changed),
    // The messenger outlives this screen, so Undo can still report from the next one.
    onUndo: () async {
      final back = await repository.undoLevelChange({for (final s in students) s.id: s.level});
      showMessageOn(messenger, levelUndoneWords(back, students.length), failed: back < students.length);
    },
  );
  return true;
}

/// How Undo went, when [back] of [total] students are on their old level.
String levelUndoneWords(int back, int total) {
  if (back == total) return 'Level change undone.';
  if (back == 0) return "Couldn't undo. Change the level again from the student page.";
  return 'Undone for $back of ${plural(total, 'student')}. Change the others again from the student page.';
}
