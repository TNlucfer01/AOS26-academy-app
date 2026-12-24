// AOS26: A-10 Assessments tab (ticket #16): one row per assessment with its
// status, levels, end time and how many took it, and New assessment.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/assessment.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/list_fab.dart';
import '../../core/ui/plan_ended_sheet.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/empty_state.dart';
import '../../students/widgets/students_screen.dart' show statusChipWords;
import '../view_models/assessments_viewmodel.dart';

class AssessmentsScreen extends StatelessWidget {
  const AssessmentsScreen({super.key, required this.viewModel, required this.planEnded});

  final AssessmentsViewModel viewModel;

  /// With an ended plan, New assessment shows the Renew sheet instead (AD-4).
  final bool planEnded;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) => Stack(
        children: [
          Column(
            children: [
              SearchBox(
                fieldKey: const Key('assessments-search'),
                clearKey: const Key('assessments-search-clear'),
                hintText: 'Search test name',
                value: viewModel.searchQuery,
                onChanged: viewModel.search,
              ),
              if (viewModel.loaded && viewModel.allAssessments.isNotEmpty) _Chips(viewModel: viewModel),
              const Divider(),
              if (viewModel.loaded && !viewModel.load.running && viewModel.loadError != null)
                RefreshErrorBanner(
                  message: "Couldn't refresh assessments. Showing the list from before.",
                  retryKey: const Key('assessments-refresh-retry'),
                  onRetry: viewModel.load.execute,
                ),
              Expanded(child: _Body(viewModel: viewModel, planEnded: planEnded)),
            ],
          ),
          // Every tab stays built, and Students has its own button: each needs its own tag.
          // The empty look has its own New assessment button, so the FAB waits.
          if (!(viewModel.loaded && viewModel.allAssessments.isEmpty))
          ListFab(
            buttonKey: const Key('assessments-new'),
            heroTag: 'assessments-new',
            onPressed: () => openUnlessPlanEnded(context, Routes.newAssessment, planEnded: planEnded),
            icon: Icons.add,
            label: 'New assessment',
          ),
        ],
      ),
    );
  }
}

/// Running, Drafts and Closed, each with its count (#137).
class _Chips extends StatelessWidget {
  const _Chips({required this.viewModel});

  final AssessmentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space2),
      child: Row(
        children: [
          for (final choice in viewModel.statusChoices) ...[
            FilterChip(
              key: Key('assessments-status-${choice.value}'),
              label: Text(statusChipWords(choice)),
              selected: viewModel.status == choice.value,
              onSelected: (_) => viewModel.chooseStatus(choice.value),
            ),
            const SizedBox(width: AppSizes.space2),
          ],
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel, required this.planEnded});

  final AssessmentsViewModel viewModel;
  final bool planEnded;

  @override
  Widget build(BuildContext context) {
    if (!viewModel.loaded) {
      return AsyncLoadView(
        running: viewModel.load.running,
        error: viewModel.loadError,
        retryKey: const Key('assessments-retry'),
        onRetry: viewModel.load.execute,
      );
    }
    final list = viewModel.assessments;
    if (list.isEmpty) {
      final query = viewModel.searchQuery.trim();
      if (viewModel.allAssessments.isNotEmpty && query.isEmpty) {
        // A chip with none: say so, and offer every assessment again.
        return Center(
          child: TextButton(
            key: const Key('assessments-chip-none'),
            onPressed: () => viewModel.chooseStatus(viewModel.status!),
            child: const Text('None here. Show all'),
          ),
        );
      }
      if (query.isNotEmpty) {
        return NoSearchMatches(
          query: query,
          clearKey: const Key('assessments-search-clear-empty'),
          onClear: () => viewModel.search(''),
        );
      }
      return EmptyState(
        titleKey: const Key('assessments-empty'),
        title: 'No assessments yet',
        body: 'Send a test to one level or a few students. Results come in as they finish.',
        icon: Icons.assignment_outlined,
        actionIcon: Icons.add_task,
        actionLabel: 'New assessment',
        actionKey: const Key('assessments-empty-new'),
        onAction: () => openUnlessPlanEnded(context, Routes.newAssessment, planEnded: planEnded),
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: ListView.separated(
        padding: EdgeInsets.only(bottom: listFabRoom(context)), // room for New assessment
        itemCount: list.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, i) => _Row(assessment: list[i]),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.assessment});

  final Assessment assessment;

  @override
  Widget build(BuildContext context) {
    final a = assessment;
    // As in the design: when it ends, then how many took it.
    final took = a.draft
        ? 'Not sent · ${a.studentCount} ${a.studentCount == 1 ? 'student' : 'students'} chosen'
        : '${a.tookCount} of ${a.studentCount} took it';
    return InfoRow(
      key: Key('assessment-${a.id}'),
      title: a.name,
      badge: StatusBadge(
        key: Key('assessment-status-${a.id}'),
        words: a.statusWords,
        tone: a.running
            ? BadgeTone.brand
            : a.draft
            ? BadgeTone.warning
            : BadgeTone.neutral,
      ),
      lines: [
        if (a.endsAt != null && !a.draft)
          Text('${a.closed ? 'Ended' : 'Ends'} ${formatDayTime(a.endsAt!)}', style: AppText.secondary),
        Text(took, style: AppText.secondary),
      ],
      // A draft opens the New assessment steps again; a sent one its results (#18).
      onTap: () => Navigator.of(context).pushNamed(a.draft ? Routes.draftAssessment(a.id) : Routes.assessment(a.id)),
    );
  }
}
