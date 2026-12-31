// AOS26: A-09 Competitions tab (ticket #13): one row per competition with
// its date, fee, seats left and status, and how many of this academy's
// students are in it. A tap opens the competition.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/money.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/empty_state.dart';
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
              child: RefreshView(
                error: viewModel.loadError,
                errorWords: "Couldn't refresh competitions. Showing the list from before.",
                onRefresh: viewModel.load.execute,
                child: list.isEmpty
                    ? (query.isNotEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              NoSearchMatches(query: query, onClear: () => viewModel.search('')),
                            ],
                          )
                        : const EmptyState(
                            titleKey: Key('competitions-empty'),
                            icon: Icons.emoji_events_outlined,
                            title: 'No competitions open',
                            body: 'Markitech posts competitions here. You can register students once one opens.',
                          ))
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSizes.space4),
                        itemCount: list.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space3),
                        itemBuilder: (context, i) => _CompetitionCard(competition: list[i]),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One competition card matching the proposed design (page 24): date box on
/// the left, title + status pill, facts, and a soft blue Register students
/// button when registration is open.
class _CompetitionCard extends StatelessWidget {
  const _CompetitionCard({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final c = competition;
    final ist = toIst(c.examOpensAt);
    final day = ist.day.toString().padLeft(2, '0');
    final month = formatMonth(c.examOpensAt).toUpperCase();
    final isOpen = c.status == CompetitionStatus.registrationOpen;
    final released = c.status == CompetitionStatus.resultsReleased;
    final mine = (released ? mySatWords(c) : null) ?? myEntriesWords(c);
    final note = competitionNote(c);
    return AppCard(
      key: Key('competition-${c.id}'),
      onTap: () => Navigator.of(context).pushNamed(
        c.status == CompetitionStatus.resultsReleased
            ? Routes.competitionResults(c.id)
            : Routes.competition(c.id),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: AppSizes.space2, horizontal: AppSizes.space1),
              decoration: BoxDecoration(
                color: AppColors.bgBrandSubtle,
                borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    day,
                    style: AppText.heading.copyWith(
                      color: AppColors.textBrandStrong,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    month,
                    style: AppText.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          c.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.label.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(width: AppSizes.space1),
                      Flexible(
                        fit: FlexFit.loose,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topRight,
                          child: StatusBadge(
                            key: Key('competition-status-${c.id}'),
                            words: c.statusWords,
                            tone: switch (c.status) {
                              CompetitionStatus.registrationOpen => BadgeTone.brand,
                              CompetitionStatus.resultsReleased => BadgeTone.success,
                              _ => BadgeTone.neutral,
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.space1),
                  Text(
                    isOpen
                        ? competitionCost(c)
                        : (c.free ? 'Free' : '${formatRupees(c.feePerStudentPaise)} per student'),
                    style: AppText.secondary,
                  ),
                  if (mine != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      mine,
                      key: Key('competition-mine-${c.id}'),
                      style: AppText.secondary.copyWith(
                        color: c.myUnpaidCount > 0 ? AppColors.textWarning : AppColors.textBrand,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  if (note != null) ...[
                    const SizedBox(height: 2),
                    Text(note, key: Key('competition-note-${c.id}'), style: AppText.secondary),
                  ],
                  if (isOpen && c.offersRegister) ...[
                    const SizedBox(height: AppSizes.space3),
                    FilledButton(
                      key: Key('competition-card-register-${c.id}'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.bgBrandMuted,
                        foregroundColor: AppColors.textBrandStrong,
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
                        elevation: 0,
                      ),
                      onPressed: () => Navigator.of(context).pushNamed(Routes.registerStudents(c.id)),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Register students', maxLines: 1),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
