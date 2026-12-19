// AOS26: the Change level sheet (ticket #12): the new level and one reason.

import 'package:material_ui/material_ui.dart';

import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/refusal_panel.dart';
import '../view_models/change_level_viewmodel.dart';

/// Opens the sheet. Returns how many students changed, or null if closed.
Future<int?> showChangeLevel(BuildContext context, ChangeLevelViewModel viewModel) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => ChangeLevelSheet(viewModel: viewModel),
  );
}

/// The words after a change: "Level changed." or "Level changed for 3 students."
String levelChangedWords(int changed) => changed == 1 ? 'Level changed.' : 'Level changed for $changed students.';

class ChangeLevelSheet extends StatefulWidget {
  const ChangeLevelSheet({super.key, required this.viewModel});

  final ChangeLevelViewModel viewModel;

  @override
  State<ChangeLevelSheet> createState() => _ChangeLevelSheetState();
}

class _ChangeLevelSheetState extends State<ChangeLevelSheet> {
  final _reason = TextEditingController();
  int? _level;

  @override
  void initState() {
    super.initState();
    widget.viewModel.save.addListener(_closeWhenSaved);
  }

  @override
  void dispose() {
    widget.viewModel.save.removeListener(_closeWhenSaved);
    _reason.dispose();
    super.dispose();
  }

  void _closeWhenSaved() {
    final result = widget.viewModel.save.result;
    if (result is Ok<int> && mounted) Navigator.of(context).pop(result.value);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final count = viewModel.studentIds.length;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSizes.space4,
        right: AppSizes.space4,
        top: AppSizes.space4,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSizes.space4,
      ),
      child: ListenableBuilder(
        listenable: viewModel.save,
        builder: (context, _) {
          final error = viewModel.error;
          return Column(
            key: const Key('change-level-sheet'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(count == 1 ? 'Change level' : 'Change level for $count students', style: AppText.heading),
              const SizedBox(height: AppSizes.space4),
              DropdownButtonFormField<int>(
                key: const Key('change-level-to'),
                initialValue: _level,
                decoration: InputDecoration(labelText: 'New level', errorText: viewModel.fieldError('toLevel')),
                items: [
                  for (final l in viewModel.levels)
                    if (l.value != viewModel.currentLevel) DropdownMenuItem(value: l.value, child: Text(l.name)),
                ],
                onChanged: (l) => setState(() => _level = l),
              ),
              const SizedBox(height: AppSizes.space4),
              TextField(
                key: const Key('change-level-reason'),
                controller: _reason,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: 'Reason',
                  hintText: 'For example: passed the Level 2 test',
                  errorText: viewModel.fieldError('reason'),
                ),
              ),
              if (error != null && error.field == null) ...[
                const SizedBox(height: AppSizes.space2),
                RefusalPanel(message: error.message, offers: error.offers),
              ],
              const SizedBox(height: AppSizes.space4),
              FilledButton(
                key: const Key('change-level-save'),
                onPressed: viewModel.save.running
                    ? null
                    : () => viewModel.save.execute((toLevel: _level ?? -1, reason: _reason.text)),
                child: BusyLabel(busy: viewModel.save.running, label: 'Change level'),
              ),
            ],
          );
        },
      ),
    );
  }
}
