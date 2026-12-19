// AOS26: A-12 Assessment results (ticket #18), with Close and Change end
// time while it is running (#19).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/assessment.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/error_message.dart';
import '../view_models/assessment_results_viewmodel.dart';

/// 492 seconds as "08:12".
String formatMinutes(int? seconds) {
  if (seconds == null) return '-';
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

class AssessmentResultsScreen extends StatelessWidget {
  const AssessmentResultsScreen({super.key, required this.viewModel});

  final AssessmentResultsViewModel viewModel;

  /// Shows [text] in a snackbar; nothing when null.
  void _say(BuildContext context, String? text) {
    if (text != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _remind(BuildContext context) async {
    await viewModel.remind.execute();
    if (!context.mounted) return;
    final n = viewModel.remind.result;
    _say(
      context,
      n is Ok<int>
          ? 'Reminder sent to the parents of ${n.value == 1 ? '1 student' : '${n.value} students'}.'
          : viewModel.errorOf(viewModel.remind),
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
    await viewModel.close.execute();
    if (!context.mounted) return;
    final n = viewModel.close.result;
    _say(
      context,
      n is Ok<int>
          ? 'Closed. ${n.value == 1 ? '1 credit' : '${n.value} credits'} came back.'
          : viewModel.errorOf(viewModel.close),
    );
  }

  Future<void> _moveEnd(BuildContext context, AssessmentResults r) async {
    final shown = toIst(r.endsAt ?? DateTime.now());
    final shownDay = DateTime(shown.year, shown.month, shown.day);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = today.add(const Duration(days: 365));
    // Only today onwards. The picker must open on a day between its first and
    // last, so a passed end opens on today and a far end stretches the last.
    final openOn = shownDay.isBefore(today) ? today : shownDay;
    final day = await showDatePicker(
      context: context,
      initialDate: openOn,
      firstDate: today,
      lastDate: shownDay.isAfter(lastDay) ? shownDay : lastDay,
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: shown.hour, minute: shown.minute),
    );
    if (time == null || !context.mounted) return;
    await viewModel.moveEnd.execute(fromIst(day, time.hour, time.minute));
    if (!context.mounted) return;
    final moved = viewModel.moveEnd.result;
    _say(
      context,
      moved is Ok<DateTime> ? 'Now ends ${formatDayTime(moved.value)}.' : viewModel.errorOf(viewModel.moveEnd),
    );
  }

  Future<void> _add(BuildContext context, AssessmentResults r) async {
    await viewModel.loadChoices.execute();
    if (!context.mounted) return;
    final choices = viewModel.loadChoices.result;
    if (choices is! Ok<AddChoices>) return _say(context, viewModel.errorOf(viewModel.loadChoices));
    if (choices.value.students.isEmpty) {
      return _say(context, 'Everyone in its levels is already in ${r.name}.');
    }
    final picked = await showDialog<List<int>>(
      context: context,
      builder: (context) => _AddStudentsDialog(name: r.name, choices: choices.value),
    );
    if (picked == null || picked.isEmpty || !context.mounted) return;
    await viewModel.addStudents.execute(picked);
    if (!context.mounted) return;
    final n = viewModel.addStudents.result;
    _say(
      context,
      n is Ok<int>
          ? 'Added ${n.value == 1 ? '1 student' : '${n.value} students'}. Their parents have been sent the test.'
          : viewModel.errorOf(viewModel.addStudents),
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
    await viewModel.removeStudent.execute(n.studentId);
    if (!context.mounted) return;
    final back = viewModel.removeStudent.result;
    _say(
      context,
      back is Ok<int>
          ? 'Removed ${n.name}. ${back.value == 1 ? '1 credit' : '${back.value} credits'} came back.'
          : viewModel.errorOf(viewModel.removeStudent),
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
              if (r != null && r.running)
                TextButton(
                  key: const Key('results-close'),
                  onPressed: viewModel.changing ? null : () => _close(context, r),
                  child: BusyLabel(busy: viewModel.close.running, label: 'Close'),
                ),
            ],
          ),
          body: r == null
              ? (viewModel.load.running
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(AppSizes.space6),
                      child: Center(
                        child: ErrorMessage(
                          message: viewModel.errorOf(viewModel.load) ?? 'Something went wrong. Please try again.',
                          retryKey: const Key('results-retry'),
                          onRetry: viewModel.load.execute,
                        ),
                      ),
                    ))
              : RefreshIndicator(
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              [r.statusWords, if (r.endsAt != null) 'ends ${formatDayTime(r.endsAt!)}'].join(' · '),
                              key: const Key('results-status'),
                              style: AppText.secondary,
                            ),
                          ),
                          if (r.running)
                            TextButton(
                              key: const Key('results-move-end'),
                              onPressed: viewModel.changing ? null : () => _moveEnd(context, r),
                              child: BusyLabel(busy: viewModel.moveEnd.running, label: 'Change'),
                            ),
                        ],
                      ),
                      Text(
                        'Took ${r.took} of ${r.assigned}${r.average == null ? '' : ' · average ${_number(r.average!)}'}',
                        key: const Key('results-took'),
                        style: AppText.label,
                      ),
                      if (r.running) ...[
                        const SizedBox(height: AppSizes.space3),
                        OutlinedButton(
                          key: const Key('results-add'),
                          onPressed: viewModel.changing ? null : () => _add(context, r),
                          child: BusyLabel(
                            busy: viewModel.loadChoices.running || viewModel.addStudents.running,
                            label: 'Add students',
                          ),
                        ),
                      ],
                      if (r.levels.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: AppSizes.space4),
                          child: Text('Nobody has taken it yet.', style: AppText.secondary),
                        ),
                      for (final level in r.levels) _LevelGroup(results: level),
                      if (r.notTaken.isNotEmpty) ...[
                        const SizedBox(height: AppSizes.space6),
                        Row(
                          children: [
                            Expanded(
                              child: Text('Not taken yet (${r.notTaken.length})', style: AppText.heading),
                            ),
                            if (r.running)
                              OutlinedButton(
                                key: const Key('results-remind'),
                                // Sized to its text: the theme's full-width buttons can't sit in a Row.
                                style: OutlinedButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
                                onPressed: viewModel.remind.running ? null : () => _remind(context),
                                child: BusyLabel(busy: viewModel.remind.running, label: 'Remind'),
                              ),
                          ],
                        ),
                        for (final n in r.notTaken)
                          ListTile(
                            key: Key('not-taken-${n.studentId}'),
                            contentPadding: EdgeInsets.zero,
                            title: Text('${n.name} · ${n.levelName}', style: AppText.body),
                            subtitle: n.started ? const Text('Taking it now', style: AppText.secondary) : null,
                            // Only those who haven't started can be removed (#20).
                            trailing: r.running && !n.started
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

String _number(double n) => n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);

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
          child: Text(n == 1 ? 'Add 1 student' : 'Add $n students'),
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
              '${row.marksWords}  ${formatMinutes(row.timeTakenSeconds)}',
              key: Key('result-marks-${row.studentId}'),
              style: AppText.body,
            ),
            // Opens the student page (#10).
            onTap: () => Navigator.of(context).pushNamed(Routes.student(row.studentId)),
          ),
      ],
    );
  }
}
