// AOS26: A-06 Students (ticket #8): search, level and status chips, and flat
// rows with the name on top and the level and status under it (AD-3).
// Press and hold rows to pick them, then Change level for all of them (#12).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/error_message.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refusal_panel.dart';
import '../../change_level/widgets/change_level_sheet.dart';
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
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space2),
            child: TextField(
              key: const Key('students-search'),
              onChanged: viewModel.search,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search by name, phone or roll number',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          _Chips(viewModel: viewModel),
          const Divider(),
          Expanded(child: _Body(viewModel: viewModel)),
            ],
          ),
          if (!viewModel.selecting)
          Positioned(
            right: AppSizes.space4,
            bottom: AppSizes.space4,
            child: FloatingActionButton.extended(
              key: const Key('students-add'),
              onPressed: () => Navigator.of(context).pushNamed(Routes.addStudent),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add student'),
            ),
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
            tooltip: 'Stop picking',
            icon: const Icon(Icons.close),
            onPressed: viewModel.clearSelection,
          ),
          Expanded(child: Text('$count picked', style: AppText.label)),
          FilledButton(
            key: const Key('students-change-level'),
            // The theme makes buttons full width; inside a Row it must size to its text.
            style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
            onPressed: () => _changeLevel(context, viewModel),
            child: const Text('Change level'),
          ),
        ],
      ),
    );
  }
}

Future<void> _changeLevel(BuildContext context, StudentsViewModel viewModel) async {
  final changed = await showChangeLevel(context, viewModel.changeLevelForSelected());
  if (changed == null || !context.mounted) return;
  viewModel.clearSelection();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(levelChangedWords(changed))));
}

class _Chips extends StatelessWidget {
  const _Chips({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final f = viewModel.filter;
    return SizedBox(
      height: AppSizes.buttonHeight,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4),
        children: [
          for (final choice in viewModel.statusChoices) ...[
            FilterChip(
              key: Key('students-status-${choice.value}'),
              label: Text(choice.words),
              selected: f.status == choice.value,
              onSelected: (_) => viewModel.chooseStatus(choice.value),
            ),
            const SizedBox(width: AppSizes.space2),
          ],
          for (final level in viewModel.levelChoices) ...[
            FilterChip(
              key: Key('students-level-${level.value}'),
              label: Text(level.words),
              selected: f.level == level.value,
              onSelected: (_) => viewModel.chooseLevel(level.value),
            ),
            const SizedBox(width: AppSizes.space2),
          ],
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    if (!viewModel.loaded) {
      if (viewModel.load.running) return const Center(child: CircularProgressIndicator());
      return Padding(
        padding: const EdgeInsets.all(AppSizes.space6),
        child: Center(
          child: ErrorMessage(
            message: viewModel.loadError ?? 'Something went wrong. Please try again.',
            retryKey: const Key('students-retry'),
            onRetry: viewModel.load.execute,
          ),
        ),
      );
    }
    final students = viewModel.students;
    if (students.isEmpty) {
      final filtered = viewModel.filter.toQuery().isNotEmpty;
      return Center(
        child: Text(
          filtered ? 'No students match.' : 'No students yet.',
          key: const Key('students-empty'),
          style: AppText.secondary,
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 88), // room for Add student
        itemCount: students.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, i) {
          final s = students[i];
          final picked = viewModel.selected.contains(s.id);
          return ListTile(
            key: Key('student-${s.id}'),
            selected: picked,
            leading: viewModel.selecting
                ? Icon(picked ? Icons.check_circle : Icons.radio_button_unchecked, key: Key('student-pick-${s.id}'))
                : null,
            title: Text(s.name, style: AppText.label),
            subtitle: Text(
              '${s.levelName} · ${s.statusWords}',
              style: AppText.secondary.copyWith(color: s.waitingApproval ? AppColors.textWarning : null),
            ),
            trailing: viewModel.selecting
                ? null
                : s.waitingApproval
                ? TextButton(
                    key: Key('student-approve-${s.id}'),
                    onPressed: () => _approve(context, viewModel, s),
                    child: const Text('Approve'),
                  )
                : const Icon(Icons.chevron_right),
            onLongPress: () => viewModel.toggleSelected(s.id),
            onTap: viewModel.selecting
                ? () => viewModel.toggleSelected(s.id)
                : () => Navigator.of(context).pushNamed(Routes.student, arguments: s.id),
          );
        },
      ),
    );
  }
}

/// Approve a waiting student from its row (#9): the login shows once, or the
/// server's refusal with its ways out.
Future<void> _approve(BuildContext context, StudentsViewModel viewModel, Student student) async {
  await viewModel.approve.execute(student.id);
  if (!context.mounted) return;
  switch (viewModel.approve.result) {
    case Ok(:final value) when value.login != null:
      await showLoginOnce(context, studentName: value.student.name, login: value.login!);
    case Failure():
      final error = viewModel.approveError;
      if (error == null) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: RefusalPanel(error: error),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
        ),
      );
    default:
      break;
  }
}
