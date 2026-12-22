// AOS26: opens the Promote confirm dialog for students picked outside the
// Promote tab (#136), and says how it went with the usual message.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/students/students_repository.dart';
import '../../domain/models/level.dart';
import '../../domain/models/promote.dart';
import '../core/themes/app_theme.dart';
import '../core/ui/owned_viewmodel.dart';
import '../core/ui/snackbar.dart';
import 'view_models/quick_promote_viewmodel.dart';
import 'widgets/promote_dialog.dart';
import 'widgets/promote_screen.dart' show promotedWords;

/// The top level: students there have nowhere to move up to.
const _topLevel = 8;

/// A student to promote, from what any list shows: id, name and level.
PromoteStudent promoteStudentOf({required int id, required String name, required int level, String? levelName}) =>
    PromoteStudent(
      id: id,
      name: name,
      level: level,
      levelName: levelName ?? levelNameOf(level),
      tests: 0,
      canPromote: level < _topLevel,
    );

/// Returns how many moved up, or null when closed.
Future<int?> showQuickPromote(
  BuildContext context,
  List<PromoteStudent> students, {
  String? initialReason,
}) async {
  final promoted = await showModalBottomSheet<List<Promoted>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bgSurface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => OwnedViewModel<QuickPromoteViewModel>(
      create: (c) => QuickPromoteViewModel(studentsRepository: c.read<StudentsRepository>(), students: students),
      builder: (vm) => PromoteDialog(viewModel: vm, initialReason: initialReason),
    ),
  );
  if (promoted == null || !context.mounted) return null;
  showMessage(context, promotedWords(promoted));
  return promoted.length;
}
