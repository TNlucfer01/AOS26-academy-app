// AOS26: A-09 Competitions tab (ticket #13): one row per competition with
// its date, fee, seats left and status, and how many of this academy's
// students are in it. A tap opens the competition.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/search_box.dart';
import '../view_models/competitions_viewmodel.dart';
import 'competition_tile.dart';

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
                          return InfoRow(
                            key: Key('competition-${c.id}'),
                            title: c.name,
                            badge: StatusBadge(
                              key: Key('competition-status-${c.id}'),
                              words: c.statusWords,
                              tone: switch (c.status) {
                                CompetitionStatus.registrationOpen => BadgeTone.brand,
                                CompetitionStatus.resultsReleased => BadgeTone.success,
                                _ => BadgeTone.neutral,
                              },
                            ),
                            lines: [
                              Text(competitionWhen(c), style: AppText.secondary),
                              Text(competitionSeats(c), style: AppText.secondary),
                              if (mine != null)
                                Text(
                                  mine,
                                  key: Key('competition-mine-${c.id}'),
                                  style: AppText.secondary.copyWith(
                                    color: c.myUnpaidCount > 0 ? AppColors.textWarning : AppColors.textBrand,
                                  ),
                                ),
                            ],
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
