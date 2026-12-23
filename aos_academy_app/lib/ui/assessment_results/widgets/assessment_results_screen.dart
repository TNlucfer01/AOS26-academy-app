// AOS26: A-12 Assessment results (ticket #18), with Close and Change end
// time while it is running (#19).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/assessment.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../../utils/text.dart';
import '../../core/action_outcome.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/header_button.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/ist_date_time_picker.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/stat_tile.dart';
import '../../promote/show_quick_promote.dart';
import '../view_models/assessment_results_viewmodel.dart';

class AssessmentResultsScreen extends StatelessWidget {
  const AssessmentResultsScreen({super.key, required this.viewModel});

  final AssessmentResultsViewModel viewModel;

  Future<void> _remind(BuildContext context) async {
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
        title: Text('Close ${r.name} now?'),
        content: const Text(
          "Students who haven't started get their credit back. Anyone taking it now keeps their full minutes.",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('close-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    await runAndReport(
      context,
      viewModel.close,
      success: (n) => 'Closed. ${plural(n, 'credit')} came back.',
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
      builder: (context) => _AddStudentsDialog(name: r.name, choices: choices),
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
            title: Text(r?.name ?? 'Assessment'),
            actions: [
              if (r != null && r.levels.any((l) => l.rows.isNotEmpty))
                // "Share" beside Close in the header, as in the redesign (#135).
                Semantics(
                  label: 'Share results with families',
                  child: HeaderButton(
                    key: const Key('results-share'),
                    onPressed: () async {
                      final opened = await viewModel.share();
                      if (!opened && context.mounted) showMessage(context, "WhatsApp didn't open. Is it on this phone?");
                    },
                    child: const Text('Share'),
                  ),
                ),
              if (r != null && r.canClose)
                HeaderButton(
                  key: const Key('results-close'),
                  onPressed: viewModel.changing ? null : () => _close(context, r),
                  child: BusyLabel(busy: viewModel.close.running, label: 'Close'),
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
                          child: RefreshIndicator(
                            onRefresh: viewModel.load.execute,
                            child: ListView(
                              padding: const EdgeInsets.symmetric(vertical: AppSizes.space4),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
                                  child: _SummaryTiles(results: r),
                                ),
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
                                            // Sized to its text: the theme's full-width buttons can't sit in a Row.
                                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                                            onPressed: viewModel.remind.running ? null : () => _remind(context),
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
                                if (r.levels.isNotEmpty) ...[
                                  const SizedBox(height: AppSizes.space4),
                                  SearchBox(
                                    fieldKey: const Key('results-search'),
                                    clearKey: const Key('results-search-clear'),
                                    hintText: 'Search name or roll no',
                                    value: viewModel.searchQuery,
                                    onChanged: viewModel.search,
                                  ),
                                ],
                                const SizedBox(height: AppSizes.space4),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        _statusLine(r),
                                        key: const Key('results-status'),
                                        style: AppText.secondary,
                                      ),
                                      if (r.canMoveEnd) ...[
                                        const SizedBox(height: AppSizes.space2),
                                        OutlinedButton(
                                          key: const Key('results-move-end'),
                                          onPressed: viewModel.changing ? null : () => _moveEnd(context, r),
                                          child: BusyLabel(busy: viewModel.moveEnd.running, label: 'Move end time'),
                                        ),
                                      ],
                                      if (r.canAddStudents) ...[
                                        const SizedBox(height: AppSizes.space2),
                                        OutlinedButton(
                                          key: const Key('results-add'),
                                          onPressed: viewModel.changing ? null : () => _add(context, r),
                                          child: BusyLabel(
                                            busy: viewModel.loadChoices.running || viewModel.addStudents.running,
                                            label: 'Add students',
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSizes.space8),
                              ],
                            ),
                          ),
                        ),
                        if (r.levels.any((l) => l.rows.isNotEmpty)) _PromoteFooter(results: r),
                      ],
                    ),
        );
      },
    );
  }
}

/// Add students (#20): pick from those not in it yet. Returns the picked ids.
class _AddStudentsDialog extends StatefulWidget {
  const _AddStudentsDialog({required this.name, required this.choices});

  final String name;
  final AddChoices choices;

  @override
  State<_AddStudentsDialog> createState() => _AddStudentsDialogState();
}

class _AddStudentsDialogState extends State<_AddStudentsDialog> {
  final _picked = <int>{};

  @override
  Widget build(BuildContext context) {
    final n = _picked.length;
    return AlertDialog(
      title: Text('Add to ${widget.name}'),
      content: SizedBox(
        // A list in a dialog needs a width, or it can't lay out.
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.choices.creditsLeft} credits left. Each student holds 1.', style: AppText.secondary),
            const SizedBox(height: AppSizes.space2),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final s in widget.choices.students)
                    CheckboxListTile(
                      key: Key('add-${s.id}'),
                      contentPadding: EdgeInsets.zero,
                      value: _picked.contains(s.id),
                      title: Text('${s.name} · ${s.levelName}', style: AppText.body),
                      onChanged: (on) => setState(() => on == true ? _picked.add(s.id) : _picked.remove(s.id)),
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
          onPressed: n == 0 ? null : () => Navigator.of(context).pop(_picked.toList()),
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

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('results-tile-took', '${results.took}/${results.assigned}', 'took'),
      ('results-tile-avg', results.averageWords ?? '-', 'avg'),
      ('results-tile-best', results.bestWords ?? '-', 'best'),
      ('results-tile-time', formatDuration(results.averageTimeSeconds), 'time'),
    ];
    return StatTileRow(
      tiles: [for (final (key, value, label) in tiles) StatTile(key: Key(key), value: value, label: label)],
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

class _PromoteFooter extends StatelessWidget {
  const _PromoteFooter({required this.results});

  final AssessmentResults results;

  static bool _isHighScore(String marksWords) {
    final parts = marksWords.split('/');
    if (parts.length != 2) return false;
    final score = double.tryParse(parts[0].trim());
    final outOf = double.tryParse(parts[1].trim());
    if (score == null || outOf == null || outOf <= 0) return false;
    return score / outOf >= 0.8;
  }

  @override
  Widget build(BuildContext context) {
    final all = [
      for (final l in results.levels)
        for (final row in l.rows)
          (
            student: promoteStudentOf(id: row.studentId, name: row.name, level: l.level, levelName: l.levelName),
            high: _isHighScore(row.marksWords),
          ),
    ];
    final high = [for (final item in all) if (item.high) item.student];
    final toPromote = high.isNotEmpty ? high : [for (final item in all) item.student];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space4),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (high.isNotEmpty) ...[
              Text(
                '${plural(high.length, 'student')} scored 80% or more',
                key: const Key('results-promote-note'),
                style: AppText.secondary,
              ),
              const SizedBox(height: AppSizes.space2),
            ],
            FilledButton.icon(
              key: const Key('results-promote'),
              onPressed: () => showQuickPromote(
                context,
                toPromote,
                initialReason: '${results.name} results',
              ),
              icon: const Icon(Icons.arrow_upward),
              label: Text(
                high.isNotEmpty ? 'Promote ${plural(high.length, 'student')}' : 'Promote',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
