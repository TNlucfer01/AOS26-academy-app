// AOS26: A-06 Students (ticket #8): search, level and status filters, and rows
// with the name only (AD-42). Press and hold rows to select them, then Promote
// or Change level for all of them from the bar at the bottom (#12, #248).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promotion_candidate.dart';
import '../../../domain/models/student.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/approve_student.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/filter_menu_button.dart';
import '../../core/ui/list_fab.dart';
import '../../core/ui/list_frame.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/plan_ended_sheet.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/selection_bar.dart';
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
          ListFrame(
            top: [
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
            ],
            list: _Body(viewModel: viewModel, planEnded: planEnded),
            bottom: viewModel.selecting ? _SelectionBar(viewModel: viewModel) : null,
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

/// Shown while rows are picked: how many, Promote, Change level, and close.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final count = viewModel.picked.length;
    return SelectionBar(
      key: const Key('students-selection'),
      count: count,
      clearKey: const Key('students-selection-clear'),
      onClear: viewModel.clearSelection,
      actions: [
        // Promote moves each picked student up one level (#136).
        OutlinedButton(
          key: const Key('students-promote'),
          style: OutlinedButton.styleFrom(minimumSize: SelectionBar.buttonSize),
          onPressed: count == 0 ? null : () => _promote(context, viewModel),
          child: const Text('Promote'),
        ),
        FilledButton(
          key: const Key('students-change-level'),
          style: FilledButton.styleFrom(minimumSize: SelectionBar.buttonSize),
          onPressed: count == 0 ? null : () => _changeLevel(context, viewModel),
          child: const Text('Change level'),
        ),
      ],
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

    return FilterBar(
      children: [
        FilterMenuButton(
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
        FilterMenuButton(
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
      return Center(
        // Scrolls when the keyboard leaves little room.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('No students match.', key: Key('students-empty'), style: AppText.secondary),
              const SizedBox(height: AppSizes.space2),
              TextButton(
                key: const Key('students-show-all'),
                onPressed: viewModel.showAll,
                child: const Text('Show all students'),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: ListView.separated(
        padding: EdgeInsets.only(bottom: viewModel.selecting ? 0 : listFabRoom(context)), // room for Add student
        itemCount: students.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, i) {
          final s = students[i];
          if (viewModel.selecting) {
            return CheckboxListTile(
              key: Key('student-${s.id}'),
              value: viewModel.isPicked(s.id),
              onChanged: (_) => viewModel.toggleSelected(s.id),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(s.name, style: AppText.label),
            );
          }
          return ListRow(
            key: Key('student-${s.id}'),
            title: s.name,
            action: s.waitingApproval
                ? TextButton(
                    key: Key('student-approve-${s.id}'),
                    onPressed: () => approveStudent(
                      context,
                      viewModel.approval,
                      id: s.id,
                      name: s.name,
                      levelName: s.levelName,
                      rollNo: s.rollNo,
                    ),
                    child: const Text('Approve'),
                  )
                : null,
            onLongPress: () => viewModel.toggleSelected(s.id),
            onTap: () => Navigator.of(context).pushNamed(Routes.student(s.id)),
          );
        },
      ),
    );
  }
}
