// AOS26: the lower part of Home (ticket #7): Needs you, the last test as
// one line (#130), the top student per level, recent assessments, and the
// quick buttons Add student (#9) and New assessment (#16).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_activity.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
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
        if (activity.lastTest != null) ...[
          const SectionTitle('Last test'),
          _LastTestRow(test: activity.lastTest!, assigned: _assignedFor(activity.lastTest!.id)),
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

  /// How many were sent the last test, when it is among the recent ones.
  int? _assignedFor(int id) {
    for (final t in activity.recentAssessments) {
      if (t.id == id) return t.assigned;
    }
    return null;
  }
}

/// Needs you (A-05): students waiting approval and unpaid competition
/// entries. Home shows it first, above the tiles, as in the redesign (#130).
class HomeNeedsYou extends StatelessWidget {
  const HomeNeedsYou({super.key, required this.activity, required this.onOpenTab, this.onOpenWaiting});

  final HomeActivity activity;
  final ValueChanged<int> onOpenTab;
  final VoidCallback? onOpenWaiting;

  @override
  Widget build(BuildContext context) {
    if (!activity.needsYou) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
    );
  }
}

String _percent(double? value) => value == null ? 'no results' : '${formatNumber(value)}%';

/// The last test as one line (#130): name and date, how many took it and
/// the overall average, worked out from the per-level averages weighted by
/// how many took it in each level.
class _LastTestRow extends StatelessWidget {
  const _LastTestRow({required this.test, this.assigned});

  final LastTest test;

  /// How many were sent it, when Home knows; otherwise only the takers show.
  final int? assigned;

  @override
  Widget build(BuildContext context) {
    final took = test.levels.fold<int>(0, (sum, l) => sum + l.took);
    final average = lastTestAverage(test);
    final sent = test.sentAt;
    final parts = [
      assigned == null ? '$took took it' : '$took of $assigned took it',
      if (average != null) 'average ${average.round()}%',
    ];
    return AppCard(
      key: const Key('home-last-test'),
      padding: EdgeInsets.zero,
      child: ListTile(
        title: Text(sent == null ? test.name : '${test.name} · ${formatDayMonth(sent)}'),
        subtitle: Text(parts.join(' · ')),
        trailing: const Icon(Icons.chevron_right),
        // Opens that test's results (A-03 to A-12).
        onTap: () => Navigator.of(context).pushNamed(Routes.assessment(test.id)),
      ),
    );
  }
}

/// The last test's average accuracy over everyone who finished it: each
/// level's average weighted by how many took it there. Null when nobody did.
double? lastTestAverage(LastTest test) {
  var total = 0.0;
  var count = 0;
  for (final l in test.levels) {
    final a = l.averageAccuracy;
    if (a == null || l.took == 0) continue;
    total += a * l.took;
    count += l.took;
  }
  return count == 0 ? null : total / count;
}
