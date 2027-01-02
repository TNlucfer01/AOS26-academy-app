// AOS26: Competition Results screen (shown when a competition is results_released).

import 'package:material_ui/material_ui.dart';

import '../../core/ui/list_sheet.dart';
import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/filter_menu_button.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/level_filter_button.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/stat_tile.dart';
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
          appBar: AppBar(title: HeaderTitle(data?.competition.name ?? 'Competition results')),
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

    return RefreshView(
      error: viewModel.loadError,
      errorWords: "Couldn't refresh. Showing what loaded before.",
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
                  'None of your students were registered for this competition.',
                  key: Key('competition-results-empty'),
                  style: AppText.secondary,
                ),
              ),
            )
          else ...[
            _SummaryRow(summary: data.summary, rows: data.results),
            // The top three are an overview, so they hide while filtering.
            if (viewModel.selectedLevel == null && query.isEmpty) _TopThree(rows: data.results),
            const Divider(),
            SearchBox(
              fieldKey: const Key('competition-results-search'),
              clearKey: const Key('competition-results-search-clear'),
              hintText: 'Search name or roll number',
              value: viewModel.searchQuery,
              onChanged: viewModel.search,
            ),
            if (choices.length > 1)
              FilterBar(
                children: [
                  LevelFilterButton(
                    choices: choices,
                    selected: viewModel.selectedLevel,
                    keyPrefix: 'competition-results-level',
                    onSelected: (level) => viewModel.selectLevel(level),
                  ),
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
          TextWithBadge(
            text: '${formatDay(competition.examOpensAt)} · ${competition.timeLimitMinutes} minute exam',
            style: AppText.secondary,
            badge: StatusBadge(
              words: competition.statusWords,
              tone: competition.status == CompetitionStatus.resultsReleased
                  ? BadgeTone.success
                  : competition.status == CompetitionStatus.registrationOpen
                  ? BadgeTone.brand
                  : BadgeTone.neutral,
            ),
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
  const _SummaryRow({required this.summary, required this.rows});

  final CompetitionResultSummary summary;

  /// Every result, whatever the search or chips show.
  final List<CompetitionResultRow> rows;

  Future<void> _show(BuildContext context, String title, List<CompetitionResultRow> list) => showListSheet(
        context,
        title: '$title (${list.length})',
        children: (sheet) => [
          for (final row in list) _ResultRow(row: row, onTap: () => openFromSheet(sheet, Routes.student(row.studentId))),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final sat = [for (final r in rows) if (!r.absent) r];
    final absent = [for (final r in rows) if (r.absent) r];
    // Each level has its own rank 1, so there can be more than one.
    final top = [for (final r in sat) if (r.rankInLevel != null && r.rankInLevel == summary.topRank) r];
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space3),
      child: StatTileRow(
        tiles: [
          StatTile(
            key: const Key('competition-tile-entered'),
            label: 'Registered',
            value: '${summary.totalEntries}',
            onTap: () => _show(context, 'Registered', rows),
          ),
          StatTile(
            key: const Key('competition-tile-sat'),
            label: 'Took exam',
            value: '${summary.satCount}',
            onTap: () => _show(context, 'Took exam', sat),
          ),
          StatTile(
            key: const Key('competition-tile-absent'),
            label: 'Absent',
            value: '${summary.absentCount}',
            onTap: () => _show(context, 'Absent', absent),
          ),
          StatTile(
            key: const Key('competition-tile-top'),
            label: 'Top rank',
            value: summary.topRank == null ? '-' : '#${summary.topRank}',
            onTap: top.isEmpty
                ? null
                : () => top.length == 1
                    ? Navigator.of(context).pushNamed(Routes.student(top.single.studentId))
                    : _show(context, 'Top rank', top),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.row, this.onTap});

  final CompetitionResultRow row;

  /// What a tap does instead of opening the student's page.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = [
      if (row.rollNo != null && row.rollNo!.isNotEmpty) row.rollNo!,
      row.slotLabel,
    ];
    // Not a ListTile: that one has no height for two large lines of marks.
    return InkWell(
      key: Key(onTap == null ? 'competition-result-${row.registrationId}' : 'sheet-result-${row.registrationId}'),
      onTap: onTap ?? () => Navigator.of(context).pushNamed(Routes.student(row.studentId)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space3),
        child: Row(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: AppSizes.space8),
              child: Text(
                row.absent || row.rankInLevel == null ? '-' : '#${row.rankInLevel}',
                textAlign: TextAlign.center,
                style: AppText.label.copyWith(
                  color: row.rankInLevel == 1 ? AppColors.textBrand : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: AppSizes.space4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.studentName, style: AppText.label.copyWith(color: AppColors.textPrimary)),
                  Text(subtitleParts.join(' · '), style: AppText.secondary),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.space2),
            if (row.absent)
              Text('Absent', style: AppText.secondary.copyWith(color: AppColors.textDanger))
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${row.score ?? 0}/${row.outOf}', style: AppText.label.copyWith(color: AppColors.textPrimary)),
                  Text(formatDuration(row.timeTakenSeconds), style: AppText.secondary),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The academy's three best results across levels, above the full list, as
/// in the redesign (#135). The best one's marks show as a green badge.
class _TopThree extends StatelessWidget {
  const _TopThree({required this.rows});

  final List<CompetitionResultRow> rows;

  @override
  Widget build(BuildContext context) {
    final ranked = [
      for (final r in rows)
        if (!r.absent && r.rankInLevel != null) r,
    ]..sort((a, b) => a.rankInLevel!.compareTo(b.rankInLevel!));
    if (ranked.length < 2) return const SizedBox.shrink();
    final top = ranked.take(3).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space3),
      child: AppCard(
        key: const Key('competition-results-top'),
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < top.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              ListTile(
                title: Text(top[i].studentName, style: AppText.label),
                subtitle: Text('${top[i].levelName} · rank ${top[i].rankInLevel}', style: AppText.secondary),
                trailing: i == 0
                    ? StatusBadge(words: '${top[i].score ?? 0}/${top[i].outOf}', tone: BadgeTone.success)
                    : Text('${top[i].score ?? 0}/${top[i].outOf}', style: AppText.label),
                onTap: () => Navigator.of(context).pushNamed(Routes.student(top[i].studentId)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
