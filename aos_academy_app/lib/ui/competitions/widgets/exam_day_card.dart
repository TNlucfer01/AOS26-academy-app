// AOS26: the exam day list on a competition's page (AD-37): while the exam is
// on, who has started, handed in or not started yet in each slot, with Call for
// the ones to hurry up.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/exam_day.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/snackbar.dart';
import '../view_models/competition_viewmodel.dart';

class ExamDayCard extends StatelessWidget {
  const ExamDayCard({super.key, required this.day, required this.viewModel});

  final ExamDay day;
  final CompetitionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('exam-day'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Semantics(header: true, child: const Text('Exam today', style: AppText.heading))),
              TextButton.icon(
                key: const Key('exam-day-refresh'),
                onPressed: viewModel.load.running ? null : viewModel.load.execute,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Refresh'),
              ),
            ],
          ),
          if (day.slots.isEmpty)
            const Text('None of your students are in this exam.', style: AppText.secondary)
          else
            for (final slot in day.slots) ...[
              const SizedBox(height: AppSizes.space3),
              Text(_heading(slot), key: Key('exam-day-slot-${slot.label}'), style: AppText.label),
              for (final s in slot.students) _StudentRow(student: s, viewModel: viewModel),
            ],
        ],
      ),
    );
  }

  /// "10:00–11:00 · now · 2 students not started".
  static String _heading(ExamDaySlot slot) {
    final notStarted = slot.students.where((s) => s.needsCall).length;
    return [
      slot.label,
      if (slot.open) 'now',
      if (notStarted > 0) '${plural(notStarted, 'student')} not started',
    ].join(' · ');
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.student, required this.viewModel});

  final ExamDayStudent student;
  final CompetitionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final phone = student.parentPhone;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.buttonHeight),
      child: Row(
        key: Key('exam-day-student-${student.studentId}'),
        children: [
          Expanded(
            child: TextWithBadge(
              text: student.name,
              style: AppText.body,
              badge: StatusBadge(
                words: student.statusWords,
                tone: switch (student.status) {
                  ExamDayStatus.handedIn => BadgeTone.success,
                  ExamDayStatus.taking => BadgeTone.brand,
                  ExamDayStatus.notStarted => BadgeTone.warning,
                  ExamDayStatus.absent => BadgeTone.danger,
                  ExamDayStatus.waiting || ExamDayStatus.unknown => BadgeTone.neutral,
                },
              ),
            ),
          ),
          if (student.needsCall && phone != null)
            IconButton(
              key: Key('exam-day-call-${student.studentId}'),
              tooltip: "Call ${student.name}'s parent",
              icon: const Icon(Icons.call_outlined, color: AppColors.textBrand),
              onPressed: () async {
                if (!await viewModel.call(phone) && context.mounted) {
                  showMessage(context, "Couldn't start the call.", failed: true);
                }
              },
            ),
        ],
      ),
    );
  }
}
