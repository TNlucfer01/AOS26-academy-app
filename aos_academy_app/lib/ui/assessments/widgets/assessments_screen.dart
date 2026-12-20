// AOS26: A-10 Assessments tab (ticket #16): one row per assessment with its
// status, levels, end time and how many took it, and New assessment.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/assessment.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/search_box.dart';
import '../view_models/assessments_viewmodel.dart';

class AssessmentsScreen extends StatelessWidget {
  const AssessmentsScreen({super.key, required this.viewModel});

  final AssessmentsViewModel viewModel;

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
              const Divider(),
              Expanded(child: _Body(viewModel: viewModel)),
            ],
          ),
          Positioned(
            right: AppSizes.space4,
            bottom: AppSizes.space4,
            child: FloatingActionButton.extended(
              // Every tab stays built, and Students has its own button: each needs its own tag.
              heroTag: 'assessments-new',
              key: const Key('assessments-new'),
              onPressed: () => Navigator.of(context).pushNamed(Routes.newAssessment),
              icon: const Icon(Icons.add),
              label: const Text('New assessment'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel});

  final AssessmentsViewModel viewModel;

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
      if (query.isNotEmpty) {
        return NoSearchMatches(
          query: query,
          clearKey: const Key('assessments-search-clear-empty'),
          onClear: () => viewModel.search(''),
        );
      }
      return const Center(
        child: Text('No assessments yet.', key: Key('assessments-empty'), style: AppText.secondary),
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 88), // room for New assessment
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
    final facts = [
      if (a.levelNames.isNotEmpty) a.levelNames.join(', '),
      a.draft ? '${a.studentCount} students' : 'Took ${a.tookCount} of ${a.studentCount}',
      if (a.endsAt != null) 'Ends ${formatDayTime(a.endsAt!)}',
    ].join(' · ');
    return ListTile(
      key: Key('assessment-${a.id}'),
      title: Text(a.name, style: AppText.label),
      subtitle: Text(facts, style: AppText.secondary),
      trailing: Chip(
        key: Key('assessment-status-${a.id}'),
        label: Text(a.statusWords),
        visualDensity: VisualDensity.compact,
        backgroundColor: a.running ? AppColors.bgBrandSubtle : null,
      ),
      // A draft opens the New assessment steps again; a sent one its results (#18).
      onTap: () => Navigator.of(context).pushNamed(a.draft ? Routes.draftAssessment(a.id) : Routes.assessment(a.id)),
    );
  }
}
