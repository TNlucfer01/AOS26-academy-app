// AOS26: A-12 Assessment results (ticket #18), with Close and Change end
// time while it is running (#19).

import 'package:material_ui/material_ui.dart';

import '../../core/ui/dialog_button.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/list_sheet.dart';
import '../../../domain/models/assessment.dart';
import '../../../domain/models/student_group.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../core/action_outcome.dart';
import '../../core/student_picker.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/confirm_remind.dart';
import '../../core/ui/header_button.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/ist_date_time_picker.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/stat_tile.dart';
import '../view_models/assessment_results_viewmodel.dart';

/// Sized to its words: the theme's full-width buttons can't sit side by side.
final _sizedToText = OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight));

class AssessmentResultsScreen extends StatelessWidget {
  const AssessmentResultsScreen({super.key, required this.viewModel});

  final AssessmentResultsViewModel viewModel;

  Future<void> _remind(BuildContext context, AssessmentResults r) async {
    final sure = await confirmRemind(context, testName: r.name, students: r.notTaken.length);
    if (!sure || !context.mounted) return;
    await runAndReport(
      context,
      viewModel.remind,
      success: (n) => 'Reminder sent to the parents of ${plural(n, 'student')}.',
    );
  }

  Future<void> _close(BuildContext context, AssessmentResults r) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('End ${r.name} now?'),
        content: const Text(
          "Students who haven't started get their credit back. Anyone taking it now keeps their full minutes.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('close-confirm'),
            style: dialogButtonStyle(),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('End test'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await runAndReport(
      context,
      viewModel.close,
      success: (n) => 'Test ended. ${plural(n, 'credit')} came back.',
    );
  }

  Future<void> _moveEnd(BuildContext context, AssessmentResults r) async {
    final next = await pickIstDateTime(context, r.endsAt ?? DateTime.now());
    if (next == null || !context.mounted) return;
    await runAndReport1(
      context,
      viewModel.moveEnd,
      next,
      success: (moved) => 'Now ends ${formatDayTime(moved)}.',
    );
  }

  Future<void> _add(BuildContext context, AssessmentResults r) async {
    final choices = await runAndReport(context, viewModel.loadChoices);
    if (choices == null || !context.mounted) return;
    if (choices.students.isEmpty) {
      return showMessage(context, 'Everyone in its levels is already in ${r.name}.');
    }
    final picked = await showDialog<List<int>>(
      context: context,
      builder: (context) => _AddStudentsDialog(name: r.name, choices: choices, groups: viewModel.groups),
    );
    if (picked == null || picked.isEmpty || !context.mounted) return;
    await runAndReport1(
      context,
      viewModel.addStudents,
      picked,
      success: (n) => 'Added ${plural(n, 'student')}. Their parents have been sent the test.',
    );
  }

  Future<void> _remove(BuildContext context, AssessmentResults r, NotTaken n) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${n.name}?'),
        content: Text("They won't take ${r.name}, and their credit comes back."),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('remove-confirm'),
            style: dialogButtonStyle(danger: true),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await runAndReport1(
      context,
      viewModel.removeStudent,
      n.studentId,
      success: (back) => 'Removed ${n.name}. ${plural(back, 'credit')} came back.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        viewModel,
        viewModel.load,
        viewModel.remind,
        viewModel.close,
        viewModel.moveEnd,
        viewModel.loadChoices,
        viewModel.addStudents,
        viewModel.removeStudent,
      ]),
      builder: (context, _) {
        final r = viewModel.results;
        return Scaffold(
          appBar: AppBar(
            title: Text(r?.name ?? 'Test'),
            actions: [
              if (r != null && r.canClose)
                HeaderButton(
                  key: const Key('results-close'),
                  onPressed: viewModel.changing ? null : () => _close(context, r),
                  child: BusyLabel(busy: viewModel.close.running, label: 'End test'),
                ),
            ],
          ),
              body: r == null
                  ? AsyncLoadView(
                      running: viewModel.load.running,
                      error: viewModel.loadError,
                      retryKey: const Key('results-retry'),
                      onRetry: viewModel.load.execute,
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: RefreshView(
                            error: viewModel.loadError,
                            errorWords: "Couldn't refresh. Showing what loaded before.",
                            onRefresh: viewModel.load.execute,
                            child: ListView(
                              padding: const EdgeInsets.symmetric(vertical: AppSizes.space4),
                              children: [
                                // As drawn (AD-23): the end time and what changes the
                                // test first, then the numbers, then the search right
                                // above the lists it searches.
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(_statusLine(r), key: const Key('results-status'), style: AppText.label),
                                      if (r.canMoveEnd || r.canAddStudents) ...[
                                        const SizedBox(height: AppSizes.space2),
                                        Wrap(
                                          spacing: AppSizes.space2,
                                          runSpacing: AppSizes.space2,
                                          children: [
                                            if (r.canMoveEnd)
                                              OutlinedButton(
                                                key: const Key('results-move-end'),
                                                style: _sizedToText,
                                                onPressed: viewModel.changing ? null : () => _moveEnd(context, r),
                                                child: BusyLabel(busy: viewModel.moveEnd.running, label: 'Move end time'),
                                              ),
                                            if (r.canAddStudents)
                                              OutlinedButton(
                                                key: const Key('results-add'),
                                                style: _sizedToText,
                                                onPressed: viewModel.changing ? null : () => _add(context, r),
                                                child: BusyLabel(
                                                  busy: viewModel.loadChoices.running || viewModel.addStudents.running,
                                                  label: 'Add students',
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                      const SizedBox(height: AppSizes.space4),
                                      _SummaryTiles(results: r),
                                    ],
                                  ),
                                ),
                                if (r.levels.isNotEmpty) ...[
                                  const SizedBox(height: AppSizes.space4),
                                  SearchBox(
                                    fieldKey: const Key('results-search'),
                                    clearKey: const Key('results-search-clear'),
                                    hintText: 'Search name or roll number',
                                    value: viewModel.searchQuery,
                                    onChanged: viewModel.search,
                                  ),
                                ],
                                if (r.levels.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space4, AppSizes.space4, 0),
                                    child: Text('Nobody has taken it yet.', style: AppText.secondary),
                                  )
                                else ...[
                                  if (viewModel.hasNoSearchMatches)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
                                      child: NoSearchMatches(
                                        query: viewModel.searchQuery.trim(),
                                        clearKey: const Key('results-search-empty-clear'),
                                        onClear: () => viewModel.search(''),
                                      ),
                                    )
                                  else
                                    for (final level in viewModel.filteredLevels)
                                      _LevelGroup(
                                        results: level,
                                        statusWords: r.statusWords,
                                        closed: r.closed,
                                      ),
                                ],
                                if (r.notTaken.isNotEmpty) ...[
                                  const SizedBox(height: AppSizes.space6),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text('Not taken yet (${r.notTaken.length})', style: AppText.heading),
                                        ),
                                        if (r.canRemind)
                                          OutlinedButton(
                                            key: const Key('results-remind'),
                                            style: _sizedToText,
                                            onPressed: viewModel.remind.running ? null : () => _remind(context, r),
                                            child: BusyLabel(busy: viewModel.remind.running, label: 'Remind'),
                                          ),
                                      ],
                                    ),
                                  ),
                                  for (final n in r.notTaken)
                                    ListTile(
                                      key: Key('not-taken-${n.studentId}'),
                                      title: Text('${n.name} · ${n.levelName}', style: AppText.body),
                                      subtitle: n.started ? const Text('Taking it now', style: AppText.secondary) : null,
                                      // Only those who haven't started can be removed (#20).
                                      trailing: r.canRemove(n)
                                          ? IconButton(
                                              key: Key('remove-${n.studentId}'),
                                              tooltip: 'Remove',
                                              icon: const Icon(Icons.remove_circle_outline),
                                              onPressed: viewModel.changing ? null : () => _remove(context, r, n),
                                            )
                                          : null,
                                      onTap: () => Navigator.of(context).pushNamed(Routes.student(n.studentId)),
                                    ),
                                ],
                                const SizedBox(height: AppSizes.space8),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
        );
      },
    );
  }
}

/// Add students (#20): pick from those not in it yet. Returns the picked ids.
class _AddStudentsDialog extends StatefulWidget {
  const _AddStudentsDialog({required this.name, required this.choices, required this.groups});

  final String name;
  final AddChoices choices;

  /// Null when they didn't load.
  final GroupList? groups;

  @override
  State<_AddStudentsDialog> createState() => _AddStudentsDialogState();
}

class _AddStudentsDialogState extends State<_AddStudentsDialog> {
  late final _picker = StudentPicker<AssessmentStudent>(
    all: () => widget.choices.students,
    idOf: (s) => s.id,
    nameOf: (s) => s.name,
    groupOf: (s) => widget.groups?.groupIdOf(s.id),
  );

  @override
  Widget build(BuildContext context) {
    final n = _picker.ids.length;
    final groupChoices = widget.groups?.choices ?? const [];
    return AlertDialog(
      title: Text('Add to ${widget.name}'),
      content: SizedBox(
        // A list in a dialog needs a width, or it can't lay out.
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${plural(widget.choices.creditsLeft, 'credit')} left. Each student uses 1.', style: AppText.secondary),
            // One group at a time, then all of it (AD-39).
            if (groupChoices.isNotEmpty) ...[
              const SizedBox(height: AppSizes.space3),
              LevelChipBar(
                choices: groupChoices,
                selected: _picker.group,
                keyPrefix: 'add-group',
                label: 'Group',
                allWords: 'All students',
                padding: EdgeInsets.zero,
                onSelected: (id) => setState(() => _picker.chooseGroup(id)),
              ),
              TextButton(
                key: const Key('add-pick-all'),
                onPressed: _picker.shown.isEmpty ? null : () => setState(_picker.toggleAllShown),
                child: const Text('Select all shown'),
              ),
            ],
            const SizedBox(height: AppSizes.space2),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final s in _picker.shown)
                    CheckboxListTile(
                      key: Key('add-${s.id}'),
                      contentPadding: EdgeInsets.zero,
                      value: _picker.isPicked(s.id),
                      title: Text('${s.name} · ${s.levelName}', style: AppText.body),
                      onChanged: (_) => setState(() => _picker.toggle(s.id)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        FilledButton(
          key: const Key('add-confirm'),
          style: dialogButtonStyle(),
          onPressed: n == 0 ? null : () => Navigator.of(context).pop(_picker.ids.toList()),
          child: Text('Add ${plural(n, 'student')}'),
        ),
      ],
    );
  }
}

String _statusLine(AssessmentResults r) {
  final end = r.endsAt == null ? null : formatDayTime(r.endsAt!);
  if (r.closed) return end == null ? 'Ended' : 'Ended $end';
  return end == null ? 'Open' : 'Open · ends $end';
}

class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.results});

  final AssessmentResults results;

  /// The row the best tile words: the first with those marks, as the server picks.
  ResultRow? get _best {
    for (final level in results.levels) {
      for (final row in level.rows) {
        if (row.marksWords == results.bestWords) return row;
      }
    }
    return null;
  }

  Future<void> _showTook(BuildContext context) => showListSheet(
        context,
        title: 'Took ${results.took} of ${results.assigned}',
        children: (sheet) => [
          for (final level in results.levels)
            for (final row in level.rows)
              ListTile(
                key: Key('took-${row.studentId}'),
                contentPadding: EdgeInsets.zero,
                title: Text(row.name, style: AppText.label),
                subtitle: Text(level.levelName, style: AppText.secondary),
                trailing: Text(row.marksWords, style: AppText.label),
                onTap: () => openFromSheet(sheet, Routes.attemptReview(row.attemptId)),
              ),
          if (results.notTaken.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.only(top: AppSizes.space4),
              child: Text('Not taken yet', style: AppText.heading),
            ),
            for (final n in results.notTaken)
              ListTile(
                key: Key('took-not-${n.studentId}'),
                contentPadding: EdgeInsets.zero,
                title: Text(n.name, style: AppText.label),
                subtitle: Text(n.levelName, style: AppText.secondary),
                onTap: () => openFromSheet(sheet, Routes.student(n.studentId)),
              ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final best = _best;
    return StatTileRow(
      tiles: [
        StatTile(
          key: const Key('results-tile-took'),
          value: '${results.took}/${results.assigned}',
          label: 'Took test',
          onTap: () => _showTook(context),
        ),
        StatTile(key: const Key('results-tile-avg'), value: results.averageWords ?? '-', label: 'Average marks'),
        StatTile(
          key: const Key('results-tile-best'),
          value: results.bestWords ?? '-',
          label: 'Best marks',
          onTap: best == null ? null : () => Navigator.of(context).pushNamed(Routes.attemptReview(best.attemptId)),
        ),
        StatTile(
          key: const Key('results-tile-time'),
          value: formatDuration(results.averageTimeSeconds),
          label: 'Average time',
        ),
      ],
    );
  }
}

class _LevelGroup extends StatelessWidget {
  const _LevelGroup({required this.results, required this.statusWords, required this.closed});

  final LevelResults results;
  final String statusWords;
  final bool closed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space6, AppSizes.space4, AppSizes.space2),
          child: Row(
            children: [
              Expanded(
                child: Text(results.levelName, key: Key('results-level-${results.level}'), style: AppText.heading),
              ),
              StatusBadge(
                words: statusWords,
                tone: closed ? BadgeTone.neutral : BadgeTone.brand,
              ),
            ],
          ),
        ),
        for (var i = 0; i < results.rows.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          Material(
            color: AppColors.bgSurface,
            child: InkWell(
              key: Key('result-${results.level}-${results.rows[i].studentId}'),
              onTap: () => Navigator.of(context).pushNamed(Routes.attemptReview(results.rows[i].attemptId)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        '#${results.rows[i].rank ?? '-'}',
                        key: Key('result-rank-${results.rows[i].studentId}'),
                        style: AppText.label.copyWith(color: AppColors.textMuted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        results.rows[i].name,
                        style: AppText.label.copyWith(color: AppColors.textPrimary),
                      ),
                    ),
                    Text(
                      results.rows[i].marksWords,
                      key: Key('result-marks-${results.rows[i].studentId}'),
                      style: AppText.label.copyWith(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
