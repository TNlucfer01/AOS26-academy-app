// AOS26: A-10 One competition (ticket #13): date, slots, fee, seats left and
// status, then this academy's own registrations with paid or not and the slot.
// Register students opens A-11 (#14) while registration is open. Pay for
// chosen unpaid entries, and each entry's Move slot and Withdraw (#15): after
// registration closes the server's words say why not.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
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
                      if (entries.competition.canRegister && viewModel.unpaid.isNotEmpty) ...[
                        const SizedBox(height: AppSizes.space2),
                        OutlinedButton.icon(
                          key: const Key('competition-pay'),
                          onPressed: () => _pay(context, viewModel, entries.competition),
                          icon: const Icon(Icons.payments_outlined),
                          label: Text('Pay for unpaid entries (${viewModel.unpaid.length})'),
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
                        for (final r in entries.registrations)
                          _EntryRow(registration: r, competition: entries.competition, viewModel: viewModel),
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

enum _EntryAction { move, withdraw }

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.registration, required this.competition, required this.viewModel});

  final Registration registration;
  final Competition competition;
  final CompetitionViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final r = registration;
    return ListTile(
      key: Key('entry-${r.id}'),
      contentPadding: EdgeInsets.zero,
      title: Text(r.studentName, style: AppText.label),
      subtitle: Text('${r.levelName} · ${r.slotLabel}', style: AppText.secondary),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            r.paidWords,
            key: Key('entry-paid-${r.id}'),
            style: AppText.label.copyWith(color: r.paid ? AppColors.textSuccess : AppColors.textWarning),
          ),
          PopupMenuButton<_EntryAction>(
            key: Key('entry-menu-${r.id}'),
            onSelected: (action) => switch (action) {
              _EntryAction.move => _moveSlot(context, viewModel, competition, r),
              _EntryAction.withdraw => _withdraw(context, viewModel, r),
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: _EntryAction.move, key: Key('entry-move-${r.id}'), child: const Text('Move slot')),
              // Paid entries can't be withdrawn.
              if (!r.paid)
                PopupMenuItem(
                  value: _EntryAction.withdraw,
                  key: Key('entry-withdraw-${r.id}'),
                  child: const Text('Withdraw'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shows [text] at once, replacing any message still on screen.
void _snack(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

Future<void> _moveSlot(
  BuildContext context,
  CompetitionViewModel viewModel,
  Competition competition,
  Registration r,
) async {
  final hour = await showDialog<int>(
    context: context,
    builder: (context) => SimpleDialog(
      key: const Key('move-slot-dialog'),
      title: Text('Move ${r.studentName} to'),
      children: [
        for (final s in competition.slots)
          if (s.hour != r.slot)
            SimpleDialogOption(
              key: Key('move-to-${s.hour}'),
              onPressed: () => Navigator.of(context).pop(s.hour),
              child: Text(s.label),
            ),
      ],
    ),
  );
  if (hour == null) return;
  await viewModel.moveSlot.execute((registrationId: r.id, slot: hour));
  if (!context.mounted) return;
  if (viewModel.moveSlot.completed) {
    _snack(context, '${r.studentName} moved.');
  } else {
    final error = viewModel.actionError(viewModel.moveSlot);
    if (error != null) _snack(context, error);
  }
}

Future<void> _withdraw(BuildContext context, CompetitionViewModel viewModel, Registration r) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Withdraw ${r.studentName}?'),
      content: const Text('Their seat is given back.'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Keep')),
        FilledButton(
          key: const Key('withdraw-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Withdraw'),
        ),
      ],
    ),
  );
  if (sure != true) return;
  await viewModel.withdraw.execute(r.id);
  if (!context.mounted) return;
  if (viewModel.withdraw.completed) {
    _snack(context, '${r.studentName} withdrawn.');
  } else {
    final error = viewModel.actionError(viewModel.withdraw);
    if (error != null) _snack(context, error);
  }
}

/// Pay (#15): choose which unpaid entries, see the total, then the Razorpay
/// link opens over the app and Waiting for payment shows.
Future<void> _pay(BuildContext context, CompetitionViewModel viewModel, Competition competition) async {
  final chosen = await showModalBottomSheet<List<int>>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PaySheet(unpaid: viewModel.unpaid, feePerStudentPaise: competition.feePerStudentPaise),
  );
  if (chosen == null || chosen.isEmpty || !context.mounted) return;
  await viewModel.pay.execute(chosen);
  if (!context.mounted) return;
  switch (viewModel.pay.result) {
    case Ok(:final value):
      await Navigator.of(context).pushNamed(Routes.payment, arguments: value.paymentId);
    default:
      final error = viewModel.actionError(viewModel.pay);
      if (error != null) _snack(context, error);
  }
}

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.unpaid, required this.feePerStudentPaise});

  final List<Registration> unpaid;
  final int feePerStudentPaise;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  late final Set<int> _chosen = {for (final r in widget.unpaid) r.id};

  @override
  Widget build(BuildContext context) {
    final total = _chosen.length * widget.feePerStudentPaise;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          key: const Key('pay-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Pay for entries', style: AppText.heading),
            for (final r in widget.unpaid)
              CheckboxListTile(
                key: Key('pay-entry-${r.id}'),
                contentPadding: EdgeInsets.zero,
                value: _chosen.contains(r.id),
                onChanged: (_) => setState(() => _chosen.contains(r.id) ? _chosen.remove(r.id) : _chosen.add(r.id)),
                title: Text(r.studentName),
                subtitle: Text(r.slotLabel),
              ),
            const SizedBox(height: AppSizes.space2),
            FilledButton(
              key: const Key('pay-confirm'),
              onPressed: _chosen.isEmpty ? null : () => Navigator.of(context).pop(_chosen.toList()..sort()),
              child: Text('Pay ${formatRupees(total)}'),
            ),
          ],
        ),
      ),
    );
  }
}
