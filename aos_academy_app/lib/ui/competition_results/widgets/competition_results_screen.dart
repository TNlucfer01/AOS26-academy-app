// AOS26: Competition Results screen (shown when a competition is results_released).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/search_box.dart';
import '../view_models/competition_results_viewmodel.dart';

class CompetitionResultsScreen extends StatelessWidget {
  const CompetitionResultsScreen({super.key, required this.viewModel});

  final CompetitionResultsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) {
        final data = viewModel.data;
        return Scaffold(
          appBar: AppBar(title: Text(data?.competition.name ?? 'Competition results')),
          body: !viewModel.loaded
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('competition-results-retry'),
                  onRetry: viewModel.load.execute,
                )
              : _Body(viewModel: viewModel, data: data!),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.viewModel, required this.data});

  final CompetitionResultsViewModel viewModel;
  final CompetitionResults data;

  @override
  Widget build(BuildContext context) {
    final c = data.competition;
    final groups = viewModel.groupedResults;
    final choices = viewModel.levelChoices;
    final query = viewModel.searchQuery.trim();

    return RefreshIndicator(
      onRefresh: viewModel.load.execute,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSizes.space8),
        children: [
          _Header(competition: c),
          if (c.status != CompetitionStatus.resultsReleased)
            const Padding(
              padding: EdgeInsets.all(AppSizes.space6),
              child: Center(
                child: Text(
                  'Results are not released yet.',
                  key: Key('competition-results-not-released'),
                  style: AppText.secondary,
                ),
              ),
            )
          else if (data.results.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppSizes.space6),
              child: Center(
                child: Text(
                  'None of your students entered this competition.',
                  key: Key('competition-results-empty'),
                  style: AppText.secondary,
                ),
              ),
            )
          else ...[
            _SummaryRow(summary: data.summary),
            const Divider(),
            SearchBox(
              fieldKey: const Key('competition-results-search'),
              clearKey: const Key('competition-results-search-clear'),
              hintText: 'Search name or roll no',
              value: viewModel.searchQuery,
              onChanged: viewModel.search,
            ),
            if (choices.length > 1)
              LevelChipBar(
                choices: choices,
                selected: viewModel.selectedLevel,
                keyPrefix: 'competition-results-level',
                onSelected: (level) => viewModel.selectLevel(level),
                leading: [
                  FilterChip(
                    key: const Key('competition-results-level-all'),
                    label: const Text('All'),
                    selected: viewModel.selectedLevel == null,
                    onSelected: (_) => viewModel.selectLevel(null),
                  ),
                  const SizedBox(width: AppSizes.space2),
                ],
              ),
            const Divider(),
            if (groups.isEmpty && query.isNotEmpty)
              NoSearchMatches(query: query, onClear: () => viewModel.search(''))
            else
              for (final group in groups) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.space4,
                    AppSizes.space4,
                    AppSizes.space4,
                    AppSizes.space1,
                  ),
                  child: Text(
                    group.levelName,
                    key: Key('competition-results-group-${group.level}'),
                    style: AppText.title,
                  ),
                ),
                for (var i = 0; i < group.rows.length; i++) ...[
                  if (i > 0) const Divider(),
                  _ResultRow(row: group.rows[i]),
                ],
              ],
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSizes.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatDay(competition.examOpensAt)} · ${competition.timeLimitMinutes} minutes per paper',
                  style: AppText.secondary,
                ),
              ),
              const SizedBox(width: AppSizes.space2),
                StatusBadge(
                  words: competition.statusWords,
                  tone: competition.status == CompetitionStatus.resultsReleased
                      ? BadgeTone.success
                      : competition.status == CompetitionStatus.registrationOpen
                      ? BadgeTone.brand
                      : BadgeTone.neutral,
                ),
            ],
          ),
          if (competition.description != null && competition.description!.isNotEmpty) ...[
            const SizedBox(height: AppSizes.space2),
            Text(competition.description!, style: AppText.body),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary});

  final CompetitionResultSummary summary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space3),
      child: Row(
        children: [
          _SummaryTile(label: 'Entered', value: '${summary.totalEntries}'),
          const SizedBox(width: AppSizes.space2),
          _SummaryTile(label: 'Sat', value: '${summary.satCount}'),
          const SizedBox(width: AppSizes.space2),
          _SummaryTile(label: 'Absent', value: '${summary.absentCount}'),
          const SizedBox(width: AppSizes.space2),
          _SummaryTile(label: 'Top rank', value: summary.topRank == null ? '-' : '#${summary.topRank}'),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.space2, horizontal: AppSizes.space2),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.borderDefault),
          borderRadius: BorderRadius.circular(AppSizes.radius),
        ),
        child: Column(
          children: [
            Text(value, style: AppText.title),
            Text(label, style: AppText.secondary),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.row});

  final CompetitionResultRow row;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = [
      if (row.rollNo != null && row.rollNo!.isNotEmpty) row.rollNo!,
      row.slotLabel,
    ];
    return ListTile(
      key: Key('competition-result-${row.registrationId}'),
      leading: SizedBox(
        width: AppSizes.space8,
        child: Center(
          child: Text(
            row.absent || row.rankInLevel == null ? '-' : '#${row.rankInLevel}',
            style: AppText.label.copyWith(
              color: row.rankInLevel == 1 ? AppColors.textBrand : AppColors.textPrimary,
            ),
          ),
        ),
      ),
      title: Text(row.studentName, style: AppText.label),
      subtitle: Text(subtitleParts.join(' · '), style: AppText.secondary),
      trailing: row.absent
          ? Text('Absent', style: AppText.secondary.copyWith(color: AppColors.textDanger))
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${row.score ?? 0}/${row.outOf}', style: AppText.label),
                Text(formatDuration(row.timeTakenSeconds), style: AppText.secondary),
              ],
            ),
      onTap: () => Navigator.of(context).pushNamed(Routes.student(row.studentId)),
    );
  }
}
