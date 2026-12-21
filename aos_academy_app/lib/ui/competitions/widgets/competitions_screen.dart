// AOS26: A-09 Competitions tab (ticket #13): one row per competition with
// its date, fee, seats left and status, and how many of this academy's
// students are in it. A tap opens the competition.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/list_row.dart';
import '../../core/ui/search_box.dart';
import '../view_models/competitions_viewmodel.dart';
import 'competition_tile.dart';

/// Below this width a competition's date, cost and status each get a line
/// (UX review, 21 Dec 2026: at 375 px they were squeezed beside the status).
const competitionNarrowRowWidth = 440.0;

class CompetitionsScreen extends StatelessWidget {
  const CompetitionsScreen({super.key, required this.viewModel});

  final CompetitionsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) {
        if (!viewModel.loaded) {
          return AsyncLoadView(
            running: viewModel.load.running,
            error: viewModel.loadError,
            retryKey: const Key('competitions-retry'),
            onRetry: viewModel.load.execute,
          );
        }
        final list = viewModel.competitions;
        final query = viewModel.searchQuery.trim();
        return Column(
          children: [
            SearchBox(
              fieldKey: const Key('competitions-search'),
              clearKey: const Key('competitions-search-clear'),
              hintText: 'Search competition',
              value: viewModel.searchQuery,
              onChanged: viewModel.search,
            ),
            const Divider(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: viewModel.load.execute,
                child: list.isEmpty
                    ? (query.isNotEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              NoSearchMatches(query: query, onClear: () => viewModel.search('')),
                            ],
                          )
                        : ListView(
                            children: const [
                              SizedBox(height: AppSizes.space8),
                              Center(
                                child: Text(
                                  'No competitions are open right now.',
                                  key: Key('competitions-empty'),
                                  style: AppText.secondary,
                                ),
                              ),
                            ],
                          ))
                    : ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, i) {
                          final c = list[i];
                          final mine = myEntriesWords(c);
                          final mineText = mine == null
                              ? null
                              : Text(
                                  mine,
                                  key: Key('competition-mine-${c.id}'),
                                  style: AppText.secondary.copyWith(
                                    color: c.myUnpaidCount > 0 ? AppColors.textWarning : AppColors.textBrand,
                                  ),
                                );
                          return ListRow(
                            key: Key('competition-${c.id}'),
                            narrowWidth: competitionNarrowRowWidth,
                            title: c.name,
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(competitionFacts(c), style: AppText.secondary),
                                ?mineText,
                              ],
                            ),
                            narrowSubtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(formatDayShortTime(c.examOpensAt), style: AppText.secondary),
                                Text(competitionCost(c), style: AppText.secondary),
                                ?mineText,
                              ],
                            ),
                            action: Chip(
                              key: Key('competition-status-${c.id}'),
                              label: Text(c.statusWords),
                              visualDensity: VisualDensity.compact,
                            ),
                            onTap: () => Navigator.of(context).pushNamed(
                              c.status == CompetitionStatus.resultsReleased
                                  ? Routes.competitionResults(c.id)
                                  : Routes.competition(c.id),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}
