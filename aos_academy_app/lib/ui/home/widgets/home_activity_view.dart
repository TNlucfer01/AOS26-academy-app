// AOS26: the parts of Home under the tiles (ticket #7, redesign #130): the
// quick buttons Add student (#9) and New assessment (#16), and the last test
// as one line. Needs you sits above the tiles (HomeNeedsYou).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_activity.dart';
import '../../../domain/models/home_today.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../../utils/money.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/callout.dart';
import '../../core/ui/even_row.dart';
import '../../core/ui/plan_ended_sheet.dart';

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
    final last = activity.lastTest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSizes.space3),
        EvenRow(
          labels: const ['Add student', 'New test'],
          style: AppText.label,
          // The sides, the icon and its gap.
          inset: 2 * AppSizes.space3 + 18 + AppSizes.space2,
          children: [
            FilledButton.icon(
              key: const Key('home-add-student'),
              style: _quick,
              onPressed: () => openUnlessPlanEnded(context, Routes.addStudent, planEnded: planEnded),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add student'),
            ),
            FilledButton.icon(
              key: const Key('home-new-assessment'),
              style: _quick,
              onPressed: () => openUnlessPlanEnded(context, Routes.newAssessment, planEnded: planEnded),
              icon: const Icon(Icons.add_task),
              label: const Text('New test'),
            ),
          ],
        ),
        if (last != null) ...[
          const SizedBox(height: AppSizes.space5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Semantics(header: true, child: const Text('Last test', style: AppText.heading))),
              TextButton(
                key: const Key('home-last-test-see'),
                onPressed: () => Navigator.of(context).pushNamed(Routes.assessment(last.id)),
                child: const Text('See results'),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space2),
          _LastTestRow(test: last, assigned: _assignedFor(last.id)),
        ],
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

/// Add student and New assessment: light blue buttons side by side, as in
/// the redesign, so the callout above stays the one strong colour.
final _quick = FilledButton.styleFrom(
  backgroundColor: AppColors.bgBrandMuted,
  foregroundColor: Palette.blue700,
  minimumSize: const Size(0, AppSizes.buttonHeight),
  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
);

/// Needs you (A-05, redesign #130): one orange box at the top of Home,
/// "2 things need you", with the one action for each thing beside it. What
/// happens today comes first: exams, then tests that end (AD-36).
class HomeNeedsYou extends StatelessWidget {
  const HomeNeedsYou({
    super.key,
    required this.activity,
    required this.onOpenTab,
    this.today = const HomeToday(),
    this.onOpenWaiting,
    required this.onApprove,
    this.onRemind,
  });

  final HomeActivity activity;
  final HomeToday today;

  /// Approves a waiting student right here (AD-40).
  final ValueChanged<WaitingStudent> onApprove;

  /// Reminds the parents about a test that ends today; null while one is being sent.
  final ValueChanged<ClosingTest>? onRemind;
  final ValueChanged<int> onOpenTab;
  final VoidCallback? onOpenWaiting;

  @override
  Widget build(BuildContext context) {
    final c = Callout.colours(CalloutTone.warning);
    final openWaiting = onOpenWaiting ?? () => onOpenTab(HomeTargets.students);
    final rows = <Widget>[
      for (final e in today.examsToday)
        _NeedsRow(
          key: Key('needs-exam-${e.competitionId}'),
          title: '${e.name} is today',
          subtitle: [for (final s in e.slots) '${plural(s.students, 'student')} at ${s.label}'].join(', '),
          onTap: () => Navigator.of(context).pushNamed(Routes.competition(e.competitionId)),
          action: OutlinedButton(
            key: Key('needs-exam-see-${e.competitionId}'),
            style: _compactOutlined,
            onPressed: () => Navigator.of(context).pushNamed(Routes.competition(e.competitionId)),
            child: const Text('See'),
          ),
        ),
      for (final t in today.closingToday)
        _NeedsRow(
          key: Key('needs-closing-${t.assessmentId}'),
          title: '${t.name} ends at ${formatShortTime(t.endsAt)}',
          subtitle: "${plural(t.notTaken, 'student')} ${t.notTaken == 1 ? "hasn't" : "haven't"} taken it",
          onTap: () => Navigator.of(context).pushNamed(Routes.assessment(t.assessmentId)),
          action: FilledButton(
            key: Key('needs-remind-${t.assessmentId}'),
            style: _compact,
            onPressed: onRemind == null ? null : () => onRemind!(t),
            child: const Text('Remind'),
          ),
        ),
      for (final s in activity.waitingApproval)
        _NeedsRow(
          key: Key('needs-student-${s.id}'),
          title: '${s.name} is waiting for approval',
          subtitle: s.levelName,
          onTap: openWaiting,
          action: FilledButton(
            key: Key('needs-approve-${s.id}'),
            style: _compact,
            onPressed: () => onApprove(s),
            child: const Text('Approve'),
          ),
        ),
      for (final e in activity.unpaidEntries)
        _NeedsRow(
          key: Key('needs-competition-${e.competitionId}'),
          title: e.competitionName,
          subtitle: '${plural(e.entries, 'unpaid student', 'unpaid students')} · ${formatRupees(e.amountPaise)}',
          // Opens that competition's entries (#13), where they are paid.
          onTap: () => Navigator.of(context).pushNamed(Routes.competition(e.competitionId)),
          action: OutlinedButton(
            key: Key('needs-pay-${e.competitionId}'),
            style: _compactOutlined,
            onPressed: () => Navigator.of(context).pushNamed(Routes.competition(e.competitionId)),
            child: const Text('Pay'),
          ),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final count = rows.length;
    return Container(
      key: const Key('home-needs-you'),
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space1),
      margin: const EdgeInsets.only(bottom: AppSizes.space3),
      decoration: BoxDecoration(
        color: c.background,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(
              children: [
                Icon(Icons.error_outline, size: 20, color: c.text),
                const SizedBox(width: AppSizes.space2),
                Expanded(
                  child: Text(
                    '${plural(count, 'thing')} need${count == 1 ? 's' : ''} you',
                    style: AppText.label.copyWith(color: c.text, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: c.border),
            rows[i],
          ],
        ],
      ),
    );
  }
}

final _compact = FilledButton.styleFrom(
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: 14),
);

final _compactOutlined = OutlinedButton.styleFrom(
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: 14),
);

class _NeedsRow extends StatelessWidget {
  const _NeedsRow({super.key, required this.title, required this.subtitle, required this.action, required this.onTap});

  final String title;
  final String subtitle;
  final Widget action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.label.copyWith(color: AppColors.textPrimary)),
                  Text(subtitle, style: AppText.secondary.copyWith(color: AppColors.textWarningStrong)),
                ],
              ),
            ),
            const SizedBox(width: AppSizes.space3),
            action,
          ],
        ),
      ),
    );
  }
}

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
      if (average != null) 'average ${formatPercent(average)}',
    ];
    return AppCard(
      key: const Key('home-last-test'),
      // Opens that test's results (A-03 to A-12).
      onTap: () => Navigator.of(context).pushNamed(Routes.assessment(test.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sent == null ? test.name : '${test.name} · ${formatDayMonth(sent)}', style: AppText.label),
                Text(parts.join(' · '), style: AppText.secondary),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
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
  return count == 0 ? null : floorPercent(total / count);
}
