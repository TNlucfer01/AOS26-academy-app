// AOS26: Promote's confirm dialog (ticket #21): the ticked students, each
// with the level they move to, and one reason. A refusal from the server
// (an ended plan) shows with its ways out, such as Renew.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/level.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/refusal_panel.dart';
import '../view_models/promote_source.dart';

/// The level a student moves to.
String nextLevelName(PromoteStudent s) => levelNameOf(s.level + 1);

/// Opens the Promote bottom sheet (#136, #21) matching the design.
Future<List<Promoted>?> showPromoteSheet(
  BuildContext context, {
  required PromoteSource viewModel,
  String? initialReason,
}) =>
    showModalBottomSheet<List<Promoted>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => PromoteDialog(viewModel: viewModel, initialReason: initialReason),
    );

class PromoteDialog extends StatefulWidget {
  const PromoteDialog({super.key, required this.viewModel, this.initialReason});

  /// The Promote tab, or a set picked elsewhere (#136).
  final PromoteSource viewModel;

  /// Optional pre-filled reason (e.g. "Weekly 14 results").
  final String? initialReason;

  @override
  State<PromoteDialog> createState() => _PromoteDialogState();
}

class _PromoteDialogState extends State<PromoteDialog> {
  late final _reason = TextEditingController(text: widget.initialReason ?? '');

  /// The students as they were ticked when the sheet opened.
  late final List<PromoteStudent> _students = widget.viewModel.ticked;

  @override
  void initState() {
    super.initState();
    widget.viewModel.promote.addListener(_closeWhenDone);
  }

  @override
  void dispose() {
    widget.viewModel.promote.removeListener(_closeWhenDone);
    _reason.dispose();
    super.dispose();
  }

  void _closeWhenDone() {
    final result = widget.viewModel.promote.result;
    if (result is Ok<List<Promoted>> && mounted) Navigator.of(context).pop(result.value);
  }

  String _namesSummary() {
    final names = [for (final s in _students) s.name];
    if (names.length == 1) return names.first;
    if (names.length == 2) return '${names[0]} and ${names[1]}';
    if (names.length <= 4) return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
    return '${names.take(3).join(', ')} and ${names.length - 3} more';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel.promote,
      builder: (context, _) {
        final refusal = viewModel.refusal;
        final studentsError = viewModel.fieldError('studentIds');
        final sameNextLevel = _students.map(nextLevelName).toSet().length == 1;
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        return Padding(
          key: const Key('promote-dialog'),
          padding: EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space4 + bottomInset),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Palette.slate300,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.space4),
                Text(
                  sameNextLevel
                      ? 'Promote ${plural(_students.length, 'student')} to ${nextLevelName(_students.first)}?'
                      : 'Promote ${plural(_students.length, 'student')}?',
                  style: AppText.title,
                ),
                const SizedBox(height: AppSizes.space2),
                if (sameNextLevel)
                  Text(
                    '${_namesSummary()}. Each family gets a message in the Student app.',
                    style: AppText.body.copyWith(color: AppColors.textSecondary, height: 1.45),
                  )
                else ...[
                  for (final s in _students)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSizes.space1),
                      child: Text(
                        '${s.name}: ${s.levelName} to ${nextLevelName(s)}',
                        key: Key('promote-dialog-student-${s.id}'),
                        style: AppText.body,
                      ),
                    ),
                  const SizedBox(height: AppSizes.space1),
                  const Text('Each family gets a message in the Student app.', style: AppText.secondary),
                ],
                const SizedBox(height: AppSizes.space4),
                const Text('Reason', style: AppText.label),
                const SizedBox(height: AppSizes.space2),
                TextField(
                  key: const Key('promote-reason'),
                  controller: _reason,
                  maxLength: 300,
                  decoration: InputDecoration(
                    hintText: 'For example: term 1 results',
                    counterText: '',
                    errorText: viewModel.fieldError('reason'),
                  ),
                ),
                if (studentsError != null)
                  Text(studentsError, style: AppText.secondary.copyWith(color: AppColors.textDanger)),
                if (refusal != null) ...[
                  const SizedBox(height: AppSizes.space2),
                  RefusalPanel(refusal: refusal),
                ],
                const SizedBox(height: AppSizes.space3),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('promote-cancel'),
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppSizes.space3),
                    Expanded(
                      child: FilledButton(
                        key: const Key('promote-confirm'),
                        onPressed: viewModel.promote.running ? null : () => viewModel.promote.execute(_reason.text),
                        child: BusyLabel(busy: viewModel.promote.running, label: 'Promote ${_students.length}'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
