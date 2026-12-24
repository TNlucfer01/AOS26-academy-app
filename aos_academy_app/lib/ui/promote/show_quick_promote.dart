// AOS26: opens the Promote sheet for students picked on the Promote tab (#21)
// or on Students (#136), and says how it went with the usual message.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/students/students_repository.dart';
import '../../domain/models/promote.dart';
import '../../utils/text.dart';
import '../core/themes/app_theme.dart';
import '../core/ui/owned_viewmodel.dart';
import '../core/ui/snackbar.dart';
import 'view_models/quick_promote_viewmodel.dart';
import 'widgets/promote_dialog.dart';

/// "Asha promoted to Level 3." or "3 students promoted."
String promotedWords(List<Promoted> promoted) => promoted.length == 1
    ? '${promoted.single.name} promoted to ${promoted.single.toLevelName}.'
    : '${plural(promoted.length, 'student')} promoted.';

/// [onPromoted] takes the ticks off the students who moved up.
Future<void> showQuickPromote(
  BuildContext context,
  List<PromoteStudent> students, {
  required VoidCallback onPromoted,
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
      create: (c) => QuickPromoteViewModel(
        studentsRepository: c.read<StudentsRepository>(),
        students: students,
        onPromoted: onPromoted,
      ),
      builder: (vm) => PromoteDialog(viewModel: vm),
    ),
  );
  if (promoted != null && context.mounted) showMessage(context, promotedWords(promoted));
}
