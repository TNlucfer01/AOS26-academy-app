// AOS26: A-10 One competition (ticket #13): date, slots, fee, seats left and
// status, then this academy's own registrations with paid or not and the slot.
// Register students opens A-11 (#14) while registration is open.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/error_message.dart';
import '../view_models/competition_viewmodel.dart';
import 'competition_tile.dart';

class CompetitionScreen extends StatelessWidget {
  const CompetitionScreen({super.key, required this.viewModel});

  final CompetitionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load]),
      builder: (context, _) {
        final entries = viewModel.entries;
        return Scaffold(
          appBar: AppBar(title: Text(entries?.competition.name ?? 'Competition')),
          body: entries == null
              ? (viewModel.load.running
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(AppSizes.space6),
                      child: Center(
                        child: ErrorMessage(
                          message: viewModel.loadError ?? 'Something went wrong. Please try again.',
                          retryKey: const Key('competition-retry'),
                          onRetry: viewModel.load.execute,
                        ),
                      ),
                    ))
              : RefreshIndicator(
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      _Details(competition: entries.competition),
                      if (entries.competition.canRegister) ...[
                        const SizedBox(height: AppSizes.space4),
                        FilledButton.icon(
                          key: const Key('competition-register'),
                          onPressed: () => Navigator.of(context)
                              .pushNamed(Routes.registerStudents, arguments: entries.competition.id),
                          icon: const Icon(Icons.how_to_reg_outlined),
                          label: const Text('Register students'),
                        ),
                      ],
                      if (entries.unpaidNote != null) ...[
                        const SizedBox(height: AppSizes.space3),
                        Text(
                          entries.unpaidNote!,
                          key: const Key('competition-unpaid-note'),
                          style: AppText.secondary.copyWith(color: AppColors.textWarning),
                        ),
                      ],
                      const SizedBox(height: AppSizes.space6),
                      const Text('Your students', style: AppText.heading),
                      const SizedBox(height: AppSizes.space2),
                      if (entries.registrations.isEmpty)
                        const Text(
                          'None of your students are registered yet.',
                          key: Key('competition-no-entries'),
                          style: AppText.secondary,
                        )
                      else
                        for (final r in entries.registrations) _EntryRow(registration: r),
                      const SizedBox(height: AppSizes.space8),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.competition});

  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final c = competition;
    final slots = c.slots.isEmpty
        ? null
        : '${c.slots.first.label.split('–').first} to ${c.slots.last.label.split('–').last}, one hour each';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(competitionFacts(c), key: const Key('competition-facts'), style: AppText.body)),
                Chip(label: Text(c.statusWords), visualDensity: VisualDensity.compact),
              ],
            ),
            if (slots != null) ...[
              const SizedBox(height: AppSizes.space2),
              Text('Slots: $slots', key: const Key('competition-slots'), style: AppText.secondary),
            ],
            const SizedBox(height: AppSizes.space1),
            Text('${c.timeLimitMinutes} minutes per paper', style: AppText.secondary),
            if (c.description != null && c.description!.trim().isNotEmpty) ...[
              const SizedBox(height: AppSizes.space2),
              Text(c.description!, style: AppText.body),
            ],
          ],
        ),
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.registration});

  final Registration registration;

  @override
  Widget build(BuildContext context) {
    final r = registration;
    return ListTile(
      key: Key('entry-${r.id}'),
      contentPadding: EdgeInsets.zero,
      title: Text(r.studentName, style: AppText.label),
      subtitle: Text('${r.levelName} · ${r.slotLabel}', style: AppText.secondary),
      trailing: Text(
        r.paidWords,
        key: Key('entry-paid-${r.id}'),
        style: AppText.label.copyWith(color: r.paid ? AppColors.textSuccess : AppColors.textWarning),
      ),
    );
  }
}
