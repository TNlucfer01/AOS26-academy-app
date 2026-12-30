// AOS26: A-06 Students (ticket #8): search, level and status chips, and flat
// rows with the name on top and the level and status under it (AD-3).
// Press and hold rows to pick them, then Change level for all of them (#12).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promotion_candidate.dart';
import '../../../domain/models/student.dart';
import '../../../routing/routes.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/list_fab.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/plan_ended_sheet.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/empty_state.dart';
import '../../change_level/show_change_level.dart';
import '../../promote/show_quick_promote.dart';
import '../view_models/students_viewmodel.dart';

class StudentsScreen extends StatelessWidget {
  const StudentsScreen({super.key, required this.viewModel, required this.planEnded});

  final StudentsViewModel viewModel;

  /// With an ended plan, Add student shows the Renew sheet instead (AD-4).
  final bool planEnded;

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
              hintText: 'Search name, phone or roll number',
              value: viewModel.filter.search,
              // StudentsViewModel already owns the 350 ms debounce timer.
              delay: Duration.zero,
              onChanged: viewModel.search,
            ),
          _Filters(viewModel: viewModel),
          if (viewModel.offersApproveAll)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space3),
              child: FilledButton(
                key: const Key('students-approve-all'),
                onPressed: () => openUnlessPlanEnded(context, Routes.approveAll, planEnded: planEnded),
                child: Text('Approve all ${viewModel.waitingCount}'),
              ),
            ),
          const Divider(),
          if (viewModel.loaded && !viewModel.load.running && viewModel.loadError != null)
            RefreshErrorBanner(
              message: "Couldn't refresh students. Showing the list from before.",
              retryKey: const Key('students-refresh-retry'),
              onRetry: viewModel.load.execute,
            ),
          Expanded(child: _Body(viewModel: viewModel, planEnded: planEnded)),
            ],
          ),
          if (!viewModel.selecting)
          ListFab(
            buttonKey: const Key('students-add'),
            heroTag: 'students-add',
            onPressed: () => openUnlessPlanEnded(context, Routes.addStudent, planEnded: planEnded),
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
    final count = viewModel.picked.length;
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
            onPressed: count == 0 ? null : () => _promote(context, viewModel),
            child: const Text('Promote'),
          ),
          const SizedBox(width: AppSizes.space2),
          FilledButton(
            key: const Key('students-change-level'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, AppSizes.buttonHeight),
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
            ),
            onPressed: count == 0 ? null : () => _changeLevel(context, viewModel),
            child: const Text('Change level'),
          ),
        ],
      ),
    );
  }
}

Future<void> _promote(BuildContext context, StudentsViewModel viewModel) async {
  final picked = [
    for (final s in viewModel.picked)
      promotionCandidate(
        id: s.id,
        name: s.name,
        level: s.level,
        levelName: s.levelName,
        active: s.status == StudentStatus.active,
      ),
  ];
  await showQuickPromote(context, picked, onPromoted: viewModel.clearSelection);
}

Future<void> _changeLevel(BuildContext context, StudentsViewModel viewModel) async {
  if (await showChangeLevel(context, viewModel.picked)) viewModel.clearSelection();
}

class _Filters extends StatelessWidget {
  const _Filters({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final f = viewModel.filter;
    final pickedLevel = viewModel.levelChoices.where((c) => c.value == f.level).firstOrNull;
    final levelLabel = pickedLevel == null
        ? (viewModel.allCount == null ? 'All levels' : 'All levels · ${viewModel.allCount}')
        : (pickedLevel.count == null ? pickedLevel.words : '${pickedLevel.words} · ${pickedLevel.count}');
    final pickedStatus = viewModel.statusChoices.where((c) => c.value == f.status).firstOrNull;
    final statusLabel = pickedStatus == null ? 'All students' : statusChipWords(pickedStatus);

    Widget dropdownButton({
      required Key key,
      required String label,
      required List<PopupMenuEntry<Object?>> items,
      required void Function(Object?) onPick,
    }) =>
        PopupMenuButton<Object?>(
          key: key,
          onSelected: onPick,
          itemBuilder: (_) => items,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              border: Border.all(color: Palette.slate300),
              borderRadius: BorderRadius.circular(AppSizes.radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.secondary.copyWith(fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space3),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSizes.space2,
          runSpacing: AppSizes.space2,
          children: [
            dropdownButton(
              key: const Key('students-level-dropdown'),
              label: levelLabel,
              items: [
                const PopupMenuItem<Object?>(
                  key: Key('students-level-menu-all'),
                  value: -1,
                  child: Text('All levels'),
                ),
                for (final c in viewModel.levelChoices)
                  PopupMenuItem<Object?>(
                    key: Key('students-level-menu-${c.value}'),
                    value: c.value,
                    child: Text(c.label),
                  ),
              ],
              onPick: (v) {
                final picked = v as int?;
                if (picked == -1) {
                  if (f.level != null) viewModel.chooseLevel(f.level);
                } else {
                  viewModel.chooseLevel(picked);
                }
              },
            ),
            dropdownButton(
              key: const Key('students-status-dropdown'),
              label: statusLabel,
              items: [
                const PopupMenuItem<Object?>(
                  key: Key('students-status-all'),
                  value: '',
                  child: Text('All students'),
                ),
                for (final choice in viewModel.statusChoices)
                  PopupMenuItem<Object?>(
                    key: Key('students-status-${choice.value}'),
                    value: choice.value,
                    child: Text(statusChipWords(choice)),
                  ),
              ],
              onPick: (v) {
                final picked = v as String?;
                if (picked == '') {
                  if (f.status != null) viewModel.chooseStatus(f.status);
                } else {
                  viewModel.chooseStatus(picked);
                }
              },
            ),
            // The groups the academy teaches together (AD-39).
            OutlinedButton.icon(
              key: const Key('students-groups'),
              // The theme makes buttons full width; beside the lists it must size to its text.
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
              ),
              onPressed: () => Navigator.of(context).pushNamed(Routes.groups),
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: const Text('Groups'),
            ),
          ],
        ),
      ),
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
  const _Body({required this.viewModel, required this.planEnded});

  final StudentsViewModel viewModel;
  final bool planEnded;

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
          body: 'Add your first student, then send them tests from the Tests tab.',
          actionLabel: 'Add student',
          actionKey: const Key('students-empty-add'),
          onAction: () => openUnlessPlanEnded(context, Routes.addStudent, planEnded: planEnded),
          secondAction: (
            key: const Key('students-empty-import'),
            label: 'Import from Excel',
            onPressed: () => openUnlessPlanEnded(context, Routes.importStudents, planEnded: planEnded),
          ),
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
          final picked = viewModel.isPicked(s.id);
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
    '' => 'There is no parent email on file, so the login will not be sent. It shows once here.',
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
                ? '${student.levelName} · Roll number ${student.rollNo}'
                : student.levelName,
            style: AppText.label,
          ),
          const SizedBox(height: AppSizes.space2),
          const Text(
            'They can log in after this. The password is shown only once.',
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
