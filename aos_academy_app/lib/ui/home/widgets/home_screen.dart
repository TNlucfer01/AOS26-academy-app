// AOS26: A-05 Home: the tiles and the plan warning (#6), then the activity
// (#7). If only the activity fails to load, the tiles still show.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_summary.dart';
import '../../../domain/models/home_today.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/text.dart';
import '../../core/action_outcome.dart';
import '../../core/credit_words.dart';
import '../../core/text_fit.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/approve_student.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/confirm_remind.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/warning_box.dart';
import '../view_models/home_viewmodel.dart';
import 'home_activity_view.dart';
import 'students_to_check.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.viewModel, required this.onOpenTab, this.onOpenWaiting});

  final HomeViewModel viewModel;

  /// Opens another tab (the Students tile and Needs you lead there).
  final ValueChanged<int> onOpenTab;

  /// Opens the Students tab showing only students waiting approval.
  final VoidCallback? onOpenWaiting;

  Future<void> _remind(BuildContext context, ClosingTest test) async {
    final sure = await confirmRemind(context, testName: test.name, students: test.notTaken);
    if (!sure || !context.mounted) return;
    await runAndReport1(
      context,
      viewModel.remind,
      test.assessmentId,
      success: (n) => 'Reminder sent to the parents of ${plural(n, 'student')}.',
    );
  }

  Future<void> _approve(BuildContext context, WaitingStudent student) => approveStudent(
        context,
        viewModel.approval,
        id: student.id,
        name: student.name,
        levelName: student.levelName,
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.remind]),
      builder: (context, _) {
        final summary = viewModel.summary;
        if (summary == null) {
          return AsyncLoadView(
            running: viewModel.load.running,
            error: viewModel.loadError,
            retryKey: const Key('home-retry'),
            onRetry: viewModel.load.execute,
          );
        }
        return RefreshView(
          error: viewModel.loadError,
          errorWords: "Couldn't refresh. Showing what loaded before.",
          onRefresh: viewModel.load.execute,
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              if (summary.planWarning != null) ...[
                _PlanWarning(message: summary.planWarning!),
                const SizedBox(height: AppSizes.space4),
              ],
              // Needs you comes first, above the tiles (#130).
              if (viewModel.activity != null)
                HomeNeedsYou(
                  activity: viewModel.activity!,
                  today: viewModel.today ?? const HomeToday(),
                  onOpenTab: onOpenTab,
                  onOpenWaiting: onOpenWaiting,
                  onApprove: (student) => _approve(context, student),
                  onRemind: viewModel.remind.running ? null : (test) => _remind(context, test),
                ),
              _Tiles(summary: summary, onOpenTab: onOpenTab),
              if (viewModel.activity != null)
                HomeActivityView(
                  activity: viewModel.activity!,
                  onOpenTab: onOpenTab,
                  onOpenWaiting: onOpenWaiting,
                  planEnded: summary.isExpired,
                ),
              if (viewModel.today != null) StudentsToCheckCard(today: viewModel.today!),
              const SizedBox(height: AppSizes.space6),
            ],
          ),
        );
      },
    );
  }
}

/// The tiles open what they count, as in the prototype (A-03): Students the
/// Students tab, Credits left and Plan ends Plan and payments.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.summary, required this.onOpenTab});

  final HomeSummary summary;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final ends = summary.planEndsAt;
    final tiles = [
      (
        key: const Key('home-tile-students'),
        label: 'Students',
        value: '${summary.studentsUsed} / ${summary.studentLimit}',
        note: 'of your limit',
        onTap: () => onOpenTab(HomeTargets.students),
      ),
      (
        key: const Key('home-tile-credits'),
        label: 'Credits',
        value: '${summary.creditsLeft}',
        note: 'of ${summary.creditsTotal}',
        onTap: () => _openPlan(context),
      ),
      (
        key: const Key('home-tile-plan'),
        label: 'Plan',
        value: summary.isExpired ? 'Ended' : plural(summary.daysLeft, 'day'),
        note: ends == null ? 'No end date' : '${summary.isExpired ? 'on' : 'ends'} ${formatDayMonth(ends)}',
        onTap: () => _openPlan(context),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // Three tiles in one row, as in the redesign (#130), or under each
        // other when their words don't fit that way (#245).
        final room = (constraints.maxWidth - 2 * AppSizes.space2) / 3 - 2 * AppSizes.space3;
        final stacked =
            widestTextIn(context, [for (final t in tiles) ...[t.label, t.note]], AppText.secondary) > room ||
            widestTextIn(context, [for (final t in tiles) t.value], AppText.stat) > room;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flex(
              direction: stacked ? Axis.vertical : Axis.horizontal,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: stacked ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
              spacing: AppSizes.space2,
              children: [
                for (final t in tiles)
                  Flexible(
                    flex: stacked ? 0 : 1,
                    fit: FlexFit.tight,
                    child: _Tile(
                      key: t.key,
                      label: t.label,
                      value: t.value,
                      note: t.note,
                      stacked: stacked,
                      onTap: t.onTap,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSizes.space2),
            const Text(creditMeans, style: AppText.secondary),
          ],
        );
      },
    );
  }
}

void _openPlan(BuildContext context) => Navigator.of(context).pushNamed(Routes.plan);

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.label,
    required this.value,
    required this.note,
    required this.stacked,
    required this.onTap,
  });

  final String label;
  final String value;
  final String note;

  /// Under the other tiles, as wide as the screen: the note sits beside the number.
  final bool stacked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSizes.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.secondary),
          const SizedBox(height: 2),
          Wrap(
            direction: stacked ? Axis.horizontal : Axis.vertical,
            crossAxisAlignment: stacked ? WrapCrossAlignment.center : WrapCrossAlignment.start,
            spacing: stacked ? AppSizes.space3 : 2,
            children: [
              Text(value, style: AppText.stat.copyWith(color: AppColors.textBrand)),
              Text(note, style: AppText.secondary),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanWarning extends StatelessWidget {
  const _PlanWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return WarningBox(
      key: const Key('home-plan-warning'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: AppText.body.copyWith(color: AppColors.textWarningStrong)),
          const SizedBox(height: AppSizes.space3),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: const Key('home-renew'),
              onPressed: () => Navigator.of(context).pushNamed(Routes.renew),
              child: const Text('Renew'),
            ),
          ),
        ],
      ),
    );
  }
}
