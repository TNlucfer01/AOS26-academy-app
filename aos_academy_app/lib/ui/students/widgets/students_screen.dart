// AOS26: A-06 Students (ticket #8): search, level and status chips, and flat
// rows with the name on top and the level and status under it (AD-3).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/error_message.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refusal_panel.dart';
import '../view_models/students_viewmodel.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key, required this.viewModel, this.onOpenStudent});

  final StudentsViewModel viewModel;

  /// Opens the student page (#10). Until then, tapping a row says so.
  final ValueChanged<Student>? onOpenStudent;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) => Stack(
        children: [
          Column(
            children: [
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
          Expanded(child: _Body(viewModel: viewModel, onOpenStudent: onOpenStudent)),
            ],
          ),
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
  const _Body({required this.viewModel, required this.onOpenStudent});

  final StudentsViewModel viewModel;
  final ValueChanged<Student>? onOpenStudent;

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
          return ListTile(
            key: Key('student-${s.id}'),
            title: Text(s.name, style: AppText.label),
            subtitle: Text(
              '${s.levelName} · ${s.statusWords}',
              style: AppText.secondary.copyWith(color: s.waitingApproval ? AppColors.textWarning : null),
            ),
            trailing: s.waitingApproval
                ? TextButton(
                    key: Key('student-approve-${s.id}'),
                    onPressed: () => _approve(context, viewModel, s),
                    child: const Text('Approve'),
                  )
                : const Icon(Icons.chevron_right),
            onTap: () {
              final open = onOpenStudent;
              if (open != null) {
                open(s);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('The student page is not available yet.')),
                );
              }
            },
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
