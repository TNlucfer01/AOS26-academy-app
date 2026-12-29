// AOS26: "Students to check on" on Home (AD-35): who missed their last tests or
// fell well below their usual accuracy. Tapping one opens their page.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/home_today.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/section_title.dart';

class StudentsToCheckCard extends StatefulWidget {
  const StudentsToCheckCard({super.key, required this.today});

  final HomeToday today;

  @override
  State<StudentsToCheckCard> createState() => _StudentsToCheckCardState();
}

class _StudentsToCheckCardState extends State<StudentsToCheckCard> {
  /// Shown before "Show all", so Home stays short.
  static const _few = 3;
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final students = widget.today.studentsToCheck;
    if (students.isEmpty) return const SizedBox.shrink();
    final shown = _all ? students : students.take(_few).toList();
    final total = widget.today.studentsToCheckTotal;
    return Column(
      key: const Key('home-students-to-check'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Students to check on ($total)'),
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final s in shown)
                ListTile(
                  key: Key('check-student-${s.id}'),
                  title: Text(s.name, style: AppText.label),
                  subtitle: Text('${s.levelName} · ${s.reasonWords}', style: AppText.secondary),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  onTap: () => Navigator.of(context).pushNamed(Routes.student(s.id)),
                ),
              if (students.length > shown.length)
                TextButton(
                  key: const Key('check-show-all'),
                  onPressed: () => setState(() => _all = true),
                  // The server sends the first 10.
                  child: Text(total > students.length ? 'Show the first ${students.length}' : 'Show all'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
