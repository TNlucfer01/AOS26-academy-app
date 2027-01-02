// AOS26: the Promote tab (ticket #21): filters for marks, several tests and
// one level, rows to tick, and Promote with a confirm dialog that lists the
// ticked students and takes one reason. The log of messages sent to
// families opens from here.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/filter_menu_button.dart';
import '../../core/ui/level_filter_button.dart';
import '../../core/ui/list_frame.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/selection_bar.dart';
import '../show_quick_promote.dart';
import '../view_models/promote_viewmodel.dart';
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
  return '${formatPercent(avg)} average over $over';
}

/// 46 or 42.5: whole numbers without a decimal, others to one place.
String _mark(double n) => n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);

class PromoteScreen extends StatelessWidget {
  const PromoteScreen({super.key, required this.viewModel});

  final PromoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) => ListFrame(
        top: [
          _Filters(viewModel: viewModel),
          const Divider(),
          if (viewModel.loaded && viewModel.eligibleStudents.isNotEmpty) _SelectAll(viewModel: viewModel),
        ],
        list: _Body(viewModel: viewModel),
        bottom: viewModel.ticked.isEmpty ? null : _PromoteBar(viewModel: viewModel),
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
          hintText: 'Search name or roll number',
          value: viewModel.searchQuery,
          onChanged: viewModel.search,
        ),
        FilterBar(
          children: [
            FilterMenuButton(
              key: const Key('promote-marks'),
              label: f.minAccuracy == null ? 'Any marks' : '${f.minAccuracy}% or more',
              items: [
                // A menu doesn't report a null pick, so Any marks is 0.
                const PopupMenuItem<Object?>(value: 0, child: Text('Any marks')),
                for (final m in PromoteViewModel.marksChoices)
                  PopupMenuItem<Object?>(value: m, child: Text('$m% or more')),
              ],
              onPick: (v) => viewModel.chooseMarks(v == 0 ? null : v as int?),
            ),
            if (viewModel.tests.isNotEmpty)
              // Several tests can be picked, so it opens a sheet; it looks like
              // the filters beside it.
              OutlinedButton.icon(
                key: const Key('promote-tests'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.bgSurface,
                  foregroundColor: AppColors.textPrimary,
                  iconColor: AppColors.textSecondary,
                  iconSize: 18,
                  textStyle: FilterMenuButton.textStyle,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
                ),
                onPressed: () async {
                  final picked = await showTestPickerSheet(
                    context,
                    tests: viewModel.testsNewestFirst,
                    selected: f.assessmentIds,
                  );
                  if (picked != null) viewModel.setTests(picked);
                },
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.expand_more),
                label: Text(f.assessmentIds.isEmpty ? 'Tests' : 'Tests (${f.assessmentIds.length})'),
              ),
            LevelFilterButton(
              choices: viewModel.levelChoices,
              selected: f.level,
              keyPrefix: 'promote-level',
              onSelected: viewModel.chooseLevel,
            ),
          ],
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
    return RefreshView(
      error: viewModel.loadError,
      errorWords: "Couldn't refresh students. Showing the list from before.",
      onRefresh: viewModel.load.execute,
      child: ListView.separated(
        itemCount: students.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, i) {
          final s = students[i];
          return CheckboxListTile(
            key: Key('promote-student-${s.id}'),
            value: viewModel.isTicked(s.id),
            onChanged: s.canPromote ? (_) => viewModel.toggle(s) : null,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(s.name, style: AppText.label),
          );
        },
      ),
    );
  }
}

/// How many of the students shown can be promoted, and Select all.
class _SelectAll extends StatelessWidget {
  const _SelectAll({required this.viewModel});

  final PromoteViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
      child: Row(
        children: [
          Expanded(
            child: Text('${viewModel.eligibleStudents.length} can be promoted', style: AppText.secondary),
          ),
          TextButton(
            key: const Key('promote-select-all'),
            onPressed: viewModel.toggleAllVisible,
            child: Text(viewModel.allVisibleTicked ? 'Clear all' : 'Select all'),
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
    return SelectionBar(
      key: const Key('promote-bar'),
      count: viewModel.ticked.length,
      clearKey: const Key('promote-clear'),
      onClear: viewModel.clearTicks,
      actions: [
        FilledButton(
          key: const Key('promote-open'),
          style: FilledButton.styleFrom(minimumSize: SelectionBar.buttonSize),
          onPressed: () => showQuickPromote(context, viewModel.ticked, onPromoted: viewModel.clearTicks),
          child: const Text('Promote'),
        ),
      ],
    );
  }
}
