// AOS26: the Promote tab (ticket #21): filters for marks, several tests and
// one level, rows to tick, and Promote with a confirm dialog that lists the
// ticked students and takes one reason. The log of messages sent to
// families opens from here.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
import '../view_models/promote_viewmodel.dart';
import 'promote_dialog.dart';
import 'test_picker_sheet.dart';

/// "Average 46/50 over 2 tests" (A-13), out of the paper. When the server
/// sends no marks out of the paper, "80% average over 2 tests". With no tests,
/// "No tests yet".
String marksWords(PromoteStudent s) {
  final avg = s.averageAccuracy;
  if (avg == null || s.tests == 0) return 'No tests yet';
  final over = plural(s.tests, 'test');
  final score = s.averageScore;
  final outOf = s.averageOutOf;
  if (score != null && outOf != null && outOf > 0) {
    return 'Average ${_mark(score)}/${_mark(outOf)} over $over';
  }
  return '${_mark(avg)}% average over $over';
}

/// 46 or 42.5: whole numbers without a decimal, others to one place.
String _mark(double n) => n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);

/// "Asha promoted to Level 3." or "3 students promoted."
String promotedWords(List<Promoted> promoted) => promoted.length == 1
    ? '${promoted.single.name} promoted to ${promoted.single.toLevelName}.'
    : '${plural(promoted.length, 'student')} promoted.';

class PromoteScreen extends StatelessWidget {
  const PromoteScreen({super.key, required this.viewModel});

  final PromoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) => Column(
        children: [
          _Filters(viewModel: viewModel),
          const Divider(),
          Expanded(child: _Body(viewModel: viewModel)),
          if (viewModel.ticked.isNotEmpty) _PromoteBar(viewModel: viewModel),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.viewModel});

  final PromoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final f = viewModel.filter;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchBox(
          fieldKey: const Key('promote-search'),
          clearKey: const Key('promote-search-clear'),
          hintText: 'Search name or roll no',
          value: viewModel.searchQuery,
          onChanged: viewModel.search,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space1),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int?>(
                  key: const Key('promote-marks'),
                  initialValue: f.minAccuracy,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Marks'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('Any marks')),
                    for (final m in PromoteViewModel.marksChoices)
                      DropdownMenuItem<int?>(value: m, child: Text('$m% or more')),
                  ],
                  onChanged: viewModel.chooseMarks,
                ),
              ),
              if (viewModel.tests.isNotEmpty) ...[
                const SizedBox(width: AppSizes.space2),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('promote-tests'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                    onPressed: () async {
                      final picked = await showTestPickerSheet(
                        context,
                        tests: viewModel.testsNewestFirst,
                        selected: f.assessmentIds,
                      );
                      if (picked != null) viewModel.setTests(picked);
                    },
                    icon: const Icon(Icons.arrow_drop_down),
                    label: Text(
                      f.assessmentIds.isEmpty ? 'Tests' : 'Tests (${f.assessmentIds.length})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        LevelChipBar(
          choices: viewModel.levelChoices,
          selected: f.level,
          keyPrefix: 'promote-level',
          onSelected: viewModel.chooseLevel,
        ),
        // Wraps onto more lines on narrow screens instead of clipping the last preset.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
          child: Wrap(
            spacing: AppSizes.space2,
            children: [
              if (!f.isEmpty)
                ActionChip(
                  key: const Key('promote-save-preset'),
                  avatar: const Icon(Icons.bookmark_add_outlined, size: 16),
                  label: const Text('Save preset'),
                  onPressed: () => _savePreset(context, viewModel),
                ),
              for (final preset in viewModel.presets)
                InputChip(
                  key: Key('promote-preset-${preset.id}'),
                  label: Text(preset.name),
                  onPressed: () => viewModel.applyPreset(preset),
                  onDeleted: preset.builtIn ? null : () => viewModel.deletePreset(preset.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

Future<void> _savePreset(BuildContext context, PromoteViewModel viewModel) async {
  final name = await showDialog<String>(
    context: context,
    builder: (context) => const _SavePresetDialog(),
  );
  if (name != null && name.trim().isNotEmpty) {
    viewModel.saveCurrentPreset(name);
  }
}

class _SavePresetDialog extends StatefulWidget {
  const _SavePresetDialog();

  @override
  State<_SavePresetDialog> createState() => _SavePresetDialogState();
}

class _SavePresetDialogState extends State<_SavePresetDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('promote-save-preset-dialog'),
      title: const Text('Save promotion preset'),
      content: TextField(
        key: const Key('promote-preset-name'),
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Preset name', hintText: 'e.g. Level 2 honours'),
      ),
      actions: [
        TextButton(
          key: const Key('promote-preset-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('promote-preset-save'),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel});

  final PromoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (!viewModel.loaded) {
      return AsyncLoadView(
        running: viewModel.load.running,
        error: viewModel.loadError,
        retryKey: const Key('promote-retry'),
        onRetry: viewModel.load.execute,
      );
    }
    final students = viewModel.students;
    if (students.isEmpty) {
      final query = viewModel.searchQuery.trim();
      if (query.isNotEmpty) {
        return NoSearchMatches(query: query, onClear: () => viewModel.search(''));
      }
      return Center(
        child: Text(
          viewModel.filter.isEmpty ? 'No students yet.' : 'No students match.',
          key: const Key('promote-empty'),
          style: AppText.secondary,
        ),
      );
    }
    final eligible = viewModel.eligibleStudents;
    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: Column(
        children: [
          if (eligible.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${eligible.length} eligible', style: AppText.secondary),
                  ),
                  TextButton(
                    key: const Key('promote-select-all'),
                    onPressed: viewModel.toggleAllVisible,
                    child: Text(viewModel.allVisibleTicked ? 'Deselect all' : 'Select all'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.separated(
              itemCount: students.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, i) {
                final s = students[i];
                return CheckboxListTile(
                  key: Key('promote-student-${s.id}'),
                  value: viewModel.isTicked(s.id),
                  onChanged: s.canPromote ? (_) => viewModel.toggle(s) : null,
                  title: Text(s.name, style: AppText.label),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown while students are ticked: how many, and Promote.
class _PromoteBar extends StatelessWidget {
  const _PromoteBar({required this.viewModel});

  final PromoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final count = viewModel.ticked.length;
    return Material(
      color: AppColors.bgSurface,
      elevation: 4,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space2, AppSizes.space2, AppSizes.space4, AppSizes.space2),
          child: Row(
            key: const Key('promote-bar'),
            children: [
              IconButton(
                key: const Key('promote-clear'),
                tooltip: 'Untick all',
                icon: const Icon(Icons.close),
                onPressed: viewModel.clearTicks,
              ),
              Expanded(child: Text('$count ticked', style: AppText.label)),
              FilledButton(
                key: const Key('promote-open'),
                // The theme makes buttons full width; inside a Row it must size to its text.
                style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                onPressed: () => _promote(context, viewModel),
                child: const Text('Promote'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _promote(BuildContext context, PromoteViewModel viewModel) async {
  final promoted = await showDialog<List<Promoted>>(
    context: context,
    builder: (_) => PromoteDialog(viewModel: viewModel),
  );
  if (promoted == null || !context.mounted) return;
  showMessage(context, promotedWords(promoted));
}
