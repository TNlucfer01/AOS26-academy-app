// AOS26: A-05 Home: the tiles and the plan warning (#6), then the activity
// (#7). If only the activity fails to load, the tiles still show.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_summary.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/error_message.dart';
import '../view_models/home_viewmodel.dart';
import 'home_activity_view.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.viewModel, required this.onOpenTab});

  final HomeViewModel viewModel;

  /// Opens another tab (Needs you and recent assessments lead there).
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) {
        final summary = viewModel.summary;
        if (summary == null) {
          if (viewModel.load.running) return const Center(child: CircularProgressIndicator());
          return Padding(
            padding: const EdgeInsets.all(AppSizes.space6),
            child: Center(
              child: ErrorMessage(
                message: viewModel.loadError ?? 'Something went wrong. Please try again.',
                retryKey: const Key('home-retry'),
                onRetry: viewModel.load.execute,
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: viewModel.load.execute,
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              if (summary.planWarning != null) ...[
                _PlanWarning(message: summary.planWarning!),
                const SizedBox(height: AppSizes.space4),
              ],
              _Tiles(summary: summary),
              if (viewModel.activity != null)
                HomeActivityView(activity: viewModel.activity!, onOpenTab: onOpenTab),
              const SizedBox(height: AppSizes.space6),
            ],
          ),
        );
      },
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles({required this.summary});

  final HomeSummary summary;

  @override
  Widget build(BuildContext context) {
    final ends = summary.planEndsAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _Tile(
                key: const Key('home-tile-students'),
                label: 'Students',
                value: '${summary.studentsUsed} / ${summary.studentLimit}',
                note: 'used of your limit',
              ),
            ),
            const SizedBox(width: AppSizes.space3),
            Expanded(
              child: _Tile(
                key: const Key('home-tile-credits'),
                label: 'Credits left',
                value: '${summary.creditsLeft}',
                note: 'of ${summary.creditsTotal}',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSizes.space3),
        _Tile(
          key: const Key('home-tile-plan'),
          label: summary.isExpired ? 'Plan ended' : 'Plan ends',
          value: ends == null ? 'No end date' : formatDay(ends),
          note: summary.isExpired ? 'Renew to keep working' : '${summary.daysLeft} days left',
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.label, required this.value, required this.note});

  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.secondary),
            const SizedBox(height: AppSizes.space1),
            Text(value, style: AppText.title),
            const SizedBox(height: AppSizes.space1),
            Text(note, style: AppText.secondary),
          ],
        ),
      ),
    );
  }
}

class _PlanWarning extends StatelessWidget {
  const _PlanWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('home-plan-warning'),
      padding: const EdgeInsets.all(AppSizes.space4),
      decoration: BoxDecoration(
        color: AppColors.bgWarningSubtle,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
          const SizedBox(height: AppSizes.space3),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: const Key('home-renew'),
              onPressed: () => Navigator.of(context).pushNamed(Routes.plan),
              child: const Text('Renew'),
            ),
          ),
        ],
      ),
    );
  }
}
