// AOS26: the lower part of Home (ticket #7): Needs you, the last test's
// results by level, the top student per level, recent assessments, and the
// quick buttons Add student (#9) and New assessment (#16).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_activity.dart';
import '../../../routing/routes.dart';
import '../../../utils/format.dart';
import '../../../utils/money.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/plan_ended_sheet.dart';
import '../../core/ui/section_title.dart';

/// Where a Home item leads: the tab index in the shell (AD-2 order).
abstract final class HomeTargets {
  static const students = 1;
  static const assessments = 2;
  static const competitions = 3;
}

class HomeActivityView extends StatelessWidget {
  const HomeActivityView({
    super.key,
    required this.activity,
    required this.onOpenTab,
    this.onOpenWaiting,
    this.planEnded = false,
  });

  final HomeActivity activity;
  final ValueChanged<int> onOpenTab;

  /// Opens the Students tab showing only students waiting approval
  /// (A-07 · Waiting approvals). Without it, the Students tab opens as it is.
  final VoidCallback? onOpenWaiting;

  /// With an ended plan, Add student and New assessment show the Renew sheet
  /// at once (A-03 · Blocked action).
  final bool planEnded;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const Key('home-add-student'),
                onPressed: () => planEnded
                    ? showPlanEndedSheet(context)
                    : Navigator.of(context).pushNamed(Routes.addStudent),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Add student'),
              ),
            ),
            const SizedBox(width: AppSizes.space3),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('home-new-assessment'),
                onPressed: () => planEnded
                    ? showPlanEndedSheet(context)
                    : Navigator.of(context).pushNamed(Routes.newAssessment),
                icon: const Icon(Icons.add_task),
                label: const Text('New assessment'),
              ),
            ),
          ],
        ),
        if (activity.needsYou) ...[
          const SectionTitle('Needs you'),
          AppCard(
            key: const Key('home-needs-you'),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final s in activity.waitingApproval)
                  ListTile(
                    key: Key('needs-student-${s.id}'),
                    leading: const Icon(Icons.how_to_reg_outlined, color: AppColors.textWarning),
                    title: Text(s.name),
                    subtitle: Text('${s.levelName} · Waiting approval'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: onOpenWaiting ?? () => onOpenTab(HomeTargets.students),
                  ),
                for (final c in activity.unpaidEntries)
                  ListTile(
                    key: Key('needs-competition-${c.competitionId}'),
                    leading: const Icon(Icons.payments_outlined, color: AppColors.textWarning),
                    title: Text(c.competitionName),
                    subtitle: Text(
                      '${plural(c.entries, 'unpaid entry', 'unpaid entries')} · ${formatRupees(c.amountPaise)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    // Opens that competition's entries (#13).
                    onTap: () => Navigator.of(context).pushNamed(Routes.competition(c.competitionId)),
                  ),
              ],
            ),
          ),
        ],
        if (activity.lastTest != null) ...[
          const SectionTitle('Last test'),
          _LastTestGraph(test: activity.lastTest!),
        ],
        if (activity.topStudents.isNotEmpty) ...[
          const SectionTitle('Top student in each level'),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final s in activity.topStudents)
                  ListTile(
                    key: Key('top-level-${s.level}'),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.bgAccentMuted,
                      foregroundColor: AppColors.textAccentStrong,
                      child: Text(s.level == 0 ? 'P' : '${s.level}'),
                    ),
                    title: Text(s.name),
                    subtitle: Text('${s.levelName} · ${_percent(s.averageAccuracy)} over ${plural(s.tests, 'test')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).pushNamed(Routes.student(s.studentId)),
                  ),
              ],
            ),
          ),
        ],
        const SectionTitle('Recent assessments'),
        if (activity.recentAssessments.isEmpty)
          const Text('No assessments sent yet.', style: AppText.secondary)
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final t in activity.recentAssessments)
                  ListTile(
                    key: Key('recent-${t.id}'),
                    title: Text(t.name),
                    subtitle: Text(
                      '${t.took} of ${t.assigned} took it'
                      '${t.averageScore == null ? '' : ' · average ${formatNumber(t.averageScore!)}'}',
                    ),
                    trailing: StatusBadge(words: t.statusWords, tone: t.running ? BadgeTone.brand : BadgeTone.neutral),
                    // Opens its results (#18).
                    onTap: () => Navigator.of(context).pushNamed(Routes.assessment(t.id)),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _percent(double? value) => value == null ? 'no results' : '${formatNumber(value)}%';

/// A simple bar per level: average accuracy out of 100.
class _LastTestGraph extends StatelessWidget {
  const _LastTestGraph({required this.test});

  final LastTest test;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('home-last-test'),
      // Opens that test's results (A-03 to A-12).
      onTap: () => Navigator.of(context).pushNamed(Routes.assessment(test.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(test.name, style: AppText.label),
          const SizedBox(height: AppSizes.space1),
          const Text('Average accuracy by level', style: AppText.secondary),
          const SizedBox(height: AppSizes.space3),
          for (final l in test.levels)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.space2),
              child: Row(
                children: [
                  SizedBox(width: 72, child: Text(l.levelName, style: AppText.secondary)),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radius),
                      child: LinearProgressIndicator(
                        value: (l.averageAccuracy ?? 0) / 100,
                        minHeight: AppSizes.space3,
                        backgroundColor: AppColors.bgBrandMuted,
                        color: AppColors.bgBrand,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.space2),
                  SizedBox(
                    width: 96,
                    child: Text(
                      '${_percent(l.averageAccuracy)} · ${l.took}',
                      style: AppText.secondary,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
