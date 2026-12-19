// AOS26: the lower part of Home (ticket #7): Needs you, the last test's
// results by level, the top student per level, recent assessments, and the
// quick buttons Add student (#9) and New assessment (#16).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_activity.dart';
import '../../../routing/routes.dart';
import '../../../utils/money.dart';
import '../../core/themes/app_theme.dart';

/// Where a Home item leads: the tab index in the shell (AD-2 order).
abstract final class HomeTargets {
  static const students = 1;
  static const assessments = 2;
  static const competitions = 3;
}

class HomeActivityView extends StatelessWidget {
  const HomeActivityView({super.key, required this.activity, required this.onOpenTab});

  final HomeActivity activity;
  final ValueChanged<int> onOpenTab;

  void _notYet(BuildContext context, String what) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$what is not available yet.')));
  }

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
                onPressed: () => Navigator.of(context).pushNamed(Routes.addStudent),
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Add student'),
              ),
            ),
            const SizedBox(width: AppSizes.space3),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('home-new-assessment'),
                onPressed: () => _notYet(context, 'New assessment'),
                icon: const Icon(Icons.add_task),
                label: const Text('New assessment'),
              ),
            ),
          ],
        ),
        if (activity.needsYou) ...[
          const _SectionTitle('Needs you'),
          Card(
            key: const Key('home-needs-you'),
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final s in activity.waitingApproval)
                  ListTile(
                    key: Key('needs-student-${s.id}'),
                    leading: const Icon(Icons.how_to_reg_outlined),
                    title: Text(s.name),
                    subtitle: Text('${s.levelName} · Waiting approval'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => onOpenTab(HomeTargets.students),
                  ),
                for (final c in activity.unpaidEntries)
                  ListTile(
                    key: Key('needs-competition-${c.competitionId}'),
                    leading: const Icon(Icons.payments_outlined),
                    title: Text(c.competitionName),
                    subtitle: Text(
                      '${c.entries} unpaid ${c.entries == 1 ? 'entry' : 'entries'} · ${formatRupees(c.amountPaise)}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    // Opens that competition's entries (#13).
                    onTap: () => Navigator.of(context).pushNamed(Routes.competition, arguments: c.competitionId),
                  ),
              ],
            ),
          ),
        ],
        if (activity.lastTest != null) ...[
          const _SectionTitle('Last test'),
          _LastTestGraph(test: activity.lastTest!),
        ],
        if (activity.topStudents.isNotEmpty) ...[
          const _SectionTitle('Top student in each level'),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final s in activity.topStudents)
                  ListTile(
                    key: Key('top-level-${s.level}'),
                    leading: CircleAvatar(
                      backgroundColor: AppColors.bgAccentSubtle,
                      foregroundColor: AppColors.textAccent,
                      child: Text(s.level == 0 ? 'P' : '${s.level}'),
                    ),
                    title: Text(s.name),
                    subtitle: Text('${s.levelName} · ${_percent(s.averageAccuracy)} over ${s.tests} '
                        '${s.tests == 1 ? 'test' : 'tests'}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).pushNamed(Routes.student, arguments: s.studentId),
                  ),
              ],
            ),
          ),
        ],
        const _SectionTitle('Recent assessments'),
        if (activity.recentAssessments.isEmpty)
          const Text('No assessments sent yet.', style: AppText.secondary)
        else
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final t in activity.recentAssessments)
                  ListTile(
                    key: Key('recent-${t.id}'),
                    title: Text(t.name),
                    subtitle: Text(
                      '${t.took} of ${t.assigned} took it'
                      '${t.averageScore == null ? '' : ' · average ${_number(t.averageScore!)}'}',
                    ),
                    trailing: _StatusChip(words: t.statusWords, running: t.running),
                    onTap: () => onOpenTab(HomeTargets.assessments),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

String _percent(double? value) => value == null ? 'no results' : '${_number(value)}%';

String _number(double value) => value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.space6, bottom: AppSizes.space2),
      child: Text(text, style: AppText.heading),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.words, required this.running});

  final String words;
  final bool running;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space2, vertical: AppSizes.space1),
      decoration: BoxDecoration(
        color: running ? AppColors.bgBrandMuted : AppColors.bgSubtle,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Text(words, style: AppText.secondary.copyWith(color: running ? AppColors.textBrand : null)),
    );
  }
}

/// A simple bar per level: average accuracy out of 100.
class _LastTestGraph extends StatelessWidget {
  const _LastTestGraph({required this.test});

  final LastTest test;

  @override
  Widget build(BuildContext context) {
    return Card(
      key: const Key('home-last-test'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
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
                          backgroundColor: AppColors.bgSubtle,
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
      ),
    );
  }
}
