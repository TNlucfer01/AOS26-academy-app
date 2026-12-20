// AOS26: A-12 Assessment results (ticket #18), with Close and Change end
// time while it is running (#19).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/assessment.dart';
import '../../../domain/models/attempt_review.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/action_outcome.dart';
import '../../core/command_api_error.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/ist_date_time_picker.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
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
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep open')),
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
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep')),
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

  Future<void> _openHardestQuestion(BuildContext context, int level, int position) async {
    viewModel.loadHardestQuestion.execute((level: level, position: position));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _HardestQuestionSheet(
        viewModel: viewModel,
        level: level,
        position: position,
      ),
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
        final filteredLevels = viewModel.filteredLevels;
        final filteredNotTaken = viewModel.filteredNotTaken;
        final searching = viewModel.search.trim().isNotEmpty;
        return Scaffold(
          appBar: AppBar(
            title: Text(r?.name ?? 'Assessment'),
            actions: [
              if (r != null && r.canClose)
                TextButton(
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
              : RefreshIndicator(
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      Text(
                        r.running
                            ? ['Open', if (r.endsAt != null) 'ends ${formatDayTime(r.endsAt!)}'].join(' · ')
                            : (r.endsAt == null ? r.statusWords : 'Ended ${formatDayTime(r.endsAt!)}'),
                        key: const Key('results-status'),
                        style: AppText.secondary,
                      ),
                      if (r.canMoveEnd || r.canAddStudents) ...[
                        const SizedBox(height: AppSizes.space2),
                        Wrap(
                          spacing: AppSizes.space2,
                          runSpacing: AppSizes.space2,
                          children: [
                            if (r.canMoveEnd)
                              OutlinedButton(
                                key: const Key('results-move-end'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                                onPressed: viewModel.changing ? null : () => _moveEnd(context, r),
                                child: BusyLabel(busy: viewModel.moveEnd.running, label: 'Move end time'),
                              ),
                            if (r.canAddStudents)
                              OutlinedButton(
                                key: const Key('results-add'),
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                                onPressed: viewModel.changing ? null : () => _add(context, r),
                                child: BusyLabel(
                                  busy: viewModel.loadChoices.running || viewModel.addStudents.running,
                                  label: 'Add students',
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSizes.space3),
                      _SummaryTiles(results: r),
                      if (r.levels.isNotEmpty) ...[
                        const SizedBox(height: AppSizes.space6),
                        _HardestQuestionsSection(
                          levels: r.levels,
                          onTapQuestion: (level, position) => _openHardestQuestion(context, level, position),
                        ),
                      ],
                      const SizedBox(height: AppSizes.space3),
                      SearchBox(
                        fieldKey: const Key('results-search'),
                        clearKey: const Key('results-search-clear'),
                        hintText: 'Search name or roll no',
                        value: viewModel.search,
                        padding: EdgeInsets.zero,
                        onChanged: viewModel.setSearch,
                      ),
                      if (r.levels.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: AppSizes.space4),
                          child: Text('Nobody has taken it yet.', style: AppText.secondary),
                        )
                      else if (searching && filteredLevels.isEmpty && filteredNotTaken.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSizes.space4),
                          child: Text(
                            'No matches for "${viewModel.search.trim()}".',
                            key: const Key('results-search-empty'),
                            style: AppText.secondary,
                          ),
                        ),
                      for (final level in filteredLevels) _LevelGroup(results: level),
                      if (r.notTaken.isNotEmpty && (!searching || filteredNotTaken.isNotEmpty)) ...[
                        const SizedBox(height: AppSizes.space6),
                        Row(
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
                        for (final n in filteredNotTaken)
                          ListTile(
                            key: Key('not-taken-${n.studentId}'),
                            contentPadding: EdgeInsets.zero,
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

class _LevelGroup extends StatelessWidget {
  const _LevelGroup({required this.results});

  final LevelResults results;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSizes.space6, bottom: AppSizes.space1),
          child: Text(results.levelName, key: Key('results-level-${results.level}'), style: AppText.heading),
        ),
        for (final row in results.rows)
          ListTile(
            key: Key('result-${results.level}-${row.studentId}'),
            contentPadding: EdgeInsets.zero,
            leading: SizedBox(
              width: 32,
              child: Text(
                '${row.rank ?? '-'}',
                key: Key('result-rank-${row.studentId}'),
                style: AppText.label.copyWith(color: AppColors.textBrand),
              ),
            ),
            title: Text(row.name, style: AppText.label),
            subtitle: Text('Rank ${row.rank ?? '-'} in ${results.levelName}', style: AppText.secondary),
            trailing: Text(
              '${row.marksWords}  ${formatDuration(row.timeTakenSeconds)}',
              key: Key('result-marks-${row.studentId}'),
              style: AppText.body,
            ),
            // Opens Attempt review (#82, #83).
            onTap: () => Navigator.of(context).pushNamed(Routes.attemptReview(row.attemptId)),
          ),
      ],
    );
  }
}

class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.results});

  final AssessmentResults results;

  @override
  Widget build(BuildContext context) {
    final avg = results.average;
    final avgText = avg == null
        ? '—'
        : '${formatNumber(avg)}${results.outOf != null && results.outOf! > 0 ? '/${results.outOf}' : ''}';
    final best = results.best;
    final bestText = best == null
        ? '—'
        : '${formatAnswerNumber(best)}${results.bestOutOf != null && results.bestOutOf! > 0 ? '/${results.bestOutOf}' : ''}';
    final timeText = results.averageTimeSeconds == null ? '—' : formatDuration(results.averageTimeSeconds);

    final tiles = [
      (const Key('tile-took'), '${results.took}/${results.assigned}', 'took'),
      (const Key('tile-avg'), avgText, 'avg'),
      (const Key('tile-best'), bestText, 'best'),
      (const Key('tile-time'), timeText, 'time'),
    ];

    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSizes.space2),
          Expanded(
            child: Container(
              key: tiles[i].$1,
              padding: const EdgeInsets.symmetric(vertical: AppSizes.space3, horizontal: AppSizes.space2),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                border: Border.all(color: AppColors.borderSubtle),
                borderRadius: BorderRadius.circular(AppSizes.radius),
              ),
              child: Column(
                children: [
                  Text(tiles[i].$2, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: AppSizes.space1),
                  Text(tiles[i].$3, style: AppText.secondary),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _HardestQuestionsSection extends StatelessWidget {
  const _HardestQuestionsSection({required this.levels, required this.onTapQuestion});

  final List<LevelResults> levels;
  final void Function(int level, int position) onTapQuestion;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Hardest questions', style: AppText.heading),
        const SizedBox(height: AppSizes.space2),
        for (final level in levels) ...[
          if (level.hardestQuestions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.space2),
              child: Text(
                '${level.levelName} · no wrong answers',
                key: Key('hardest-none-${level.level}'),
                style: AppText.secondary,
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSizes.space2, bottom: AppSizes.space1),
              child: Text(level.levelName, style: AppText.label),
            ),
            for (final q in level.hardestQuestions)
              ListTile(
                key: Key('hardest-${level.level}-${q.position}'),
                contentPadding: EdgeInsets.zero,
                title: Text('Q${q.position}  ${q.sum}', style: AppText.body),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${q.wrongCount}/${q.outOf} wrong', style: AppText.secondary),
                    const SizedBox(width: AppSizes.space1),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () => onTapQuestion(level.level, q.position),
              ),
          ],
        ],
      ],
    );
  }
}

class _HardestQuestionSheet extends StatelessWidget {
  const _HardestQuestionSheet({
    required this.viewModel,
    required this.level,
    required this.position,
  });

  final AssessmentResultsViewModel viewModel;
  final int level;
  final int position;

  @override
  Widget build(BuildContext context) {
    final cmd = viewModel.loadHardestQuestion;
    return ListenableBuilder(
      listenable: cmd,
      builder: (context, _) {
        final detail = switch (cmd.result) {
          Ok(:final value) => value,
          _ => null,
        };
        final error = cmd.errorMessage;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.space4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (cmd.running)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSizes.space6),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (error != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(error, style: AppText.error),
                      const SizedBox(height: AppSizes.space3),
                      OutlinedButton(
                        onPressed: () => cmd.execute((level: level, position: position)),
                        child: const Text('Try again'),
                      ),
                    ],
                  )
                else if (detail != null) ...[
                  Text(
                    '${detail.levelName} · Q${detail.question.position} · ${detail.question.typeWords}',
                    key: const Key('hardest-sheet-title'),
                    style: AppText.label,
                  ),
                  const SizedBox(height: AppSizes.space1),
                  Text(
                    '${detail.question.sum} = ${formatAnswerNumber(detail.question.rightAnswer)}',
                    key: const Key('hardest-sheet-sum'),
                    style: AppText.heading,
                  ),
                  const SizedBox(height: AppSizes.space1),
                  Text(
                    '${detail.question.wrongCount} of ${detail.question.outOf} got it wrong',
                    key: const Key('hardest-sheet-count'),
                    style: AppText.secondary,
                  ),
                  const SizedBox(height: AppSizes.space3),
                  const Divider(),
                  if (detail.wrongStudents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.space3),
                      child: Text('No wrong answers.', style: AppText.secondary),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: detail.wrongStudents.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final s = detail.wrongStudents[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: AppSizes.space2),
                            child: Row(
                              children: [
                                Expanded(child: Text(s.name, style: AppText.body)),
                                Text(
                                  s.answerGiven == null ? '—' : formatAnswerNumber(s.answerGiven!),
                                  style: AppText.label.copyWith(color: AppColors.textDanger),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
                const SizedBox(height: AppSizes.space3),
                FilledButton(
                  key: const Key('hardest-sheet-close'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
