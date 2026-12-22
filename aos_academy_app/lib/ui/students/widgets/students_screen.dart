// AOS26: A-06 Students (ticket #8): search, level and status chips, and flat
// rows with the name on top and the level and status under it (AD-3).
// Press and hold rows to pick them, then Change level for all of them (#12).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/list_fab.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/empty_state.dart';
import '../../change_level/show_change_level.dart';
import '../../promote/show_quick_promote.dart';
import '../view_models/students_viewmodel.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key, required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) => Stack(
        children: [
          Column(
            children: [
          if (viewModel.selecting)
            _SelectionBar(viewModel: viewModel)
          else
            SearchBox(
              fieldKey: const Key('students-search'),
              clearKey: const Key('students-search-clear'),
              hintText: 'Search name, phone or roll no',
              value: viewModel.filter.search,
              // StudentsViewModel already owns the 350 ms debounce timer.
              delay: Duration.zero,
              onChanged: viewModel.search,
            ),
          _Chips(viewModel: viewModel),
          const Divider(),
          if (viewModel.loaded && !viewModel.load.running && viewModel.loadError != null)
            RefreshErrorBanner(
              message: "Couldn't refresh students. Showing the list from before.",
              retryKey: const Key('students-refresh-retry'),
              onRetry: viewModel.load.execute,
            ),
          Expanded(child: _Body(viewModel: viewModel)),
            ],
          ),
          if (!viewModel.selecting)
          ListFab(
            buttonKey: const Key('students-add'),
            heroTag: 'students-add',
            onPressed: () => Navigator.of(context).pushNamed(Routes.addStudent),
            icon: Icons.person_add_alt_1_outlined,
            label: 'Add student',
          ),
        ],
      ),
    );
  }
}

/// Shown while rows are picked: how many, Change level, and close.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final count = viewModel.selected.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space2, AppSizes.space2, AppSizes.space4, AppSizes.space2),
      child: Row(
        key: const Key('students-selection'),
        children: [
          IconButton(
            key: const Key('students-selection-clear'),
            tooltip: 'Clear selection',
            icon: const Icon(Icons.close),
            onPressed: viewModel.clearSelection,
          ),
          Expanded(child: Text('$count selected', style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
          // Promote moves each picked student up one level (#136).
          OutlinedButton(
            key: const Key('students-promote'),
            // The theme makes buttons full width; inside a Row it must size to its text.
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, AppSizes.buttonHeight),
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
            ),
            onPressed: () => _promote(context, viewModel),
            child: const Text('Promote'),
          ),
          const SizedBox(width: AppSizes.space2),
          FilledButton(
            key: const Key('students-change-level'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.buttonHeight),
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
            ),
            onPressed: () => _changeLevel(context, viewModel),
            child: const Text('Change level'),
          ),
        ],
      ),
    );
  }
}

Future<void> _promote(BuildContext context, StudentsViewModel viewModel) async {
  final picked = [
    for (final s in viewModel.students)
      if (viewModel.selected.contains(s.id))
        promoteStudentOf(id: s.id, name: s.name, level: s.level, levelName: s.levelName),
  ];
  final moved = await showQuickPromote(context, picked);
  if (moved != null && context.mounted) viewModel.clearSelection();
}

Future<void> _changeLevel(BuildContext context, StudentsViewModel viewModel) async {
  final before = {
    for (final s in viewModel.students)
      if (viewModel.selected.contains(s.id)) s.id: s.level,
  };
  final changed = await showChangeLevel(context, studentIds: viewModel.selected.toList()..sort());
  if (changed == null || !context.mounted) return;
  viewModel.clearSelection();
  showLevelChanged(context, changed, before);
}

class _Chips extends StatelessWidget {
  const _Chips({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final f = viewModel.filter;
    return LevelChipBar(
      choices: viewModel.levelChoices,
      selected: f.level,
      keyPrefix: 'students-level',
      onSelected: viewModel.chooseLevel,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
      leading: [
        for (final choice in viewModel.statusChoices) ...[
          FilterChip(
            key: Key('students-status-${choice.value}'),
            label: Text(statusChipWords(choice)),
            selected: f.status == choice.value,
            onSelected: (_) => viewModel.chooseStatus(choice.value),
          ),
          const SizedBox(width: AppSizes.space2),
        ],
      ],
    );
  }
}

/// A status chip's words with the academy's count, e.g. "Waiting approval 3"
/// (A-07). An older server sends no count, so the words stand alone.
String statusChipWords(StatusChoice choice) {
  final count = choice.count;
  return count == null ? choice.words : '${choice.words} $count';
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (!viewModel.loaded) {
      return AsyncLoadView(
        running: viewModel.load.running,
        error: viewModel.loadError,
        retryKey: const Key('students-retry'),
        onRetry: viewModel.load.execute,
      );
    }
    final students = viewModel.students;
    if (students.isEmpty) {
      final filtered = viewModel.filter.toQuery().isNotEmpty;
      if (!filtered) {
        return EmptyState(
          titleKey: const Key('students-empty'),
          icon: Icons.groups_outlined,
          actionIcon: Icons.person_add_alt_1_outlined,
          title: 'No students yet',
          body: 'Add your first student, then send them tests from Assessments.',
          actionLabel: 'Add student',
          actionKey: const Key('students-empty-add'),
          onAction: () => Navigator.of(context).pushNamed(Routes.addStudent),
        );
      }
      return const Center(
        child: Text('No students match.', key: Key('students-empty'), style: AppText.secondary),
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: ListView.separated(
        padding: EdgeInsets.only(bottom: listFabRoom(context)), // room for Add student
        itemCount: students.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, i) {
          final s = students[i];
          final picked = viewModel.selected.contains(s.id);
          return ListRow(
            key: Key('student-${s.id}'),
            selected: picked,
            leading: viewModel.selecting
                ? Icon(picked ? Icons.check_circle : Icons.radio_button_unchecked, key: Key('student-pick-${s.id}'))
                : null,
            title: s.name,
            action: !viewModel.selecting && s.waitingApproval
                ? TextButton(
                    key: Key('student-approve-${s.id}'),
                    onPressed: () => _approve(context, viewModel, s),
                    child: const Text('Approve'),
                  )
                : null,
            trailing: viewModel.selecting || s.waitingApproval ? null : const Icon(Icons.chevron_right),
            onLongPress: () => viewModel.toggleSelected(s.id),
            onTap: viewModel.selecting
                ? () => viewModel.toggleSelected(s.id)
                : () => Navigator.of(context).pushNamed(Routes.student(s.id)),
          );
        },
      ),
    );
  }
}

/// Approve a waiting student from its row (#9) after confirming: the login
/// shows once, or the server's refusal with its ways out.
Future<void> _approve(BuildContext context, StudentsViewModel viewModel, Student student) async {
  final email = await viewModel.loginEmailOf(student.id);
  if (!context.mounted) return;
  final sendTo = switch (email) {
    null => 'The login will be emailed to the parent email on file.',
    '' => 'There is no parent email on file, so the login will not be sent. It shows once here for you to share.',
    _ => 'The login will be emailed to $email.',
  };
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('approve-confirm-dialog'),
      title: Text('Approve ${student.name}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            student.rollNo != null && student.rollNo!.isNotEmpty
                ? '${student.levelName} · Roll ${student.rollNo}'
                : student.levelName,
            style: AppText.label,
          ),
          const SizedBox(height: AppSizes.space2),
          const Text(
            'This will activate the student account and generate a one-time login password.',
            style: AppText.body,
          ),
          const SizedBox(height: AppSizes.space2),
          Text(sendTo, key: const Key('approve-send-to'), style: AppText.label),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('approve-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('approve-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Approve'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await viewModel.approve.execute(student.id);
  if (!context.mounted) return;
  switch (viewModel.approve.result) {
    case Ok(:final value) when value.login != null:
      await showLoginOnce(context, studentName: value.student.name, login: value.login!);
    case Failure():
      final refusal = viewModel.approveRefusal;
      if (refusal == null) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: RefusalPanel(refusal: refusal),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
        ),
      );
    default:
      break;
  }
}
