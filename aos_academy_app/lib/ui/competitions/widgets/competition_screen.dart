// AOS26: A-10 One competition (ticket #13): date, slots, fee, seats left and
// status, then this academy's own registrations with paid or not and the slot.
// Register students opens A-11 (#14) while registration is open. Pay for
// chosen unpaid entries, and each entry's Move slot and Withdraw (#15): after
// registration closes the server's words say why not.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/money.dart';
import '../../core/action_outcome.dart';
import '../../core/show_payment.dart';
import '../../core/text_fit.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/dialog_button.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/refresh_view.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/text_beside.dart';
import '../view_models/competition_viewmodel.dart';
import 'competition_tile.dart';
import 'exam_day_card.dart';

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
          appBar: AppBar(title: HeaderTitle(entries?.competition.name ?? 'Competition')),
          body: entries == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('competition-retry'),
                  onRetry: viewModel.load.execute,
                )
              : RefreshView(
                  error: viewModel.loadError,
                  errorWords: "Couldn't refresh. Showing what loaded before.",
                  onRefresh: viewModel.load.execute,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSizes.space4),
                    children: [
                      _Details(competition: entries.competition),
                      if (viewModel.examDay case final day?) ...[
                        const SizedBox(height: AppSizes.space4),
                        ExamDayCard(day: day, viewModel: viewModel),
                      ],
                      if (entries.competition.offersRegister) ...[
                        const SizedBox(height: AppSizes.space4),
                        FilledButton.icon(
                          key: const Key('competition-register'),
                          onPressed: () => Navigator.of(context)
                              .pushNamed(Routes.registerStudents(entries.competition.id)),
                          icon: const Icon(Icons.how_to_reg_outlined),
                          label: const Text('Register students'),
                        ),
                      ],
                      if (entries.canPay) ...[
                        const SizedBox(height: AppSizes.space2),
                        OutlinedButton.icon(
                          key: const Key('competition-pay'),
                          onPressed: () => _pay(context, viewModel, entries.competition),
                          icon: const Icon(Icons.payments_outlined),
                          label: Text('Pay for unpaid students (${viewModel.unpaid.length})'),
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
                      // Change exam times goes under the heading when there is no room beside it.
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('Your students (${entries.registrations.length})', style: AppText.heading),
                          if (!viewModel.moveMode && viewModel.movableRegistrations.isNotEmpty)
                            TextButton.icon(
                              key: const Key('competition-bulk-move'),
                              onPressed: () => viewModel.startMoveMode(),
                              icon: const Icon(Icons.swap_horiz, size: 18),
                              label: const Text('Change exam times'),
                            ),
                        ],
                      ),
                      if (viewModel.moveMode) ...[
                        const SizedBox(height: AppSizes.space2),
                        _BulkMoveBar(viewModel: viewModel, competition: entries.competition),
                      ],
                      const SizedBox(height: AppSizes.space2),
                      if (entries.registrations.isEmpty)
                        const Text(
                          'None of your students are registered yet.',
                          key: Key('competition-no-entries'),
                          style: AppText.secondary,
                        )
                      else ...[
                        SearchBox(
                          fieldKey: const Key('competition-entries-search'),
                          clearKey: const Key('competition-entries-search-clear'),
                          hintText: 'Search name or roll number',
                          value: viewModel.searchQuery,
                          padding: const EdgeInsets.only(bottom: AppSizes.space2),
                          onChanged: viewModel.search,
                        ),
                        if (viewModel.registrations.isEmpty)
                          NoSearchMatches(
                            query: viewModel.searchQuery.trim(),
                            onClear: () => viewModel.search(''),
                          )
                        else
                          for (final r in viewModel.registrations)
                            _EntryRow(registration: r, competition: entries.competition, viewModel: viewModel),
                      ],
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
        : '${c.slots.first.label.split('–').first} to ${c.slots.last.label.split('–').last}';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextWithBadge(
            text: competitionFacts(c),
            textKey: const Key('competition-facts'),
            style: AppText.body,
            badge: StatusBadge(
              words: c.statusWords,
              tone: c.status == CompetitionStatus.resultsReleased
                  ? BadgeTone.success
                  : c.status == CompetitionStatus.registrationOpen
                  ? BadgeTone.brand
                  : BadgeTone.neutral,
            ),
          ),
          // One line, as in the design: "Slots 9:00 to 12:00 · 60 min paper".
          const SizedBox(height: AppSizes.space2),
          Text(
            [if (slots != null) 'Exam times $slots', '${c.timeLimitMinutes} min exam'].join(' · '),
            key: const Key('competition-slots'),
            style: AppText.secondary,
          ),
        ],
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
    final movable = r.canMove(competition);
    final selected = viewModel.selectedForMove.contains(r.id);
    return ListTile(
      key: Key('entry-${r.id}'),
      contentPadding: EdgeInsets.zero,
      selected: viewModel.moveMode && selected,
      leading: viewModel.moveMode
          ? Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              key: Key('entry-pick-${r.id}'),
              color: movable ? null : AppColors.textSecondary,
            )
          : null,
      title: viewModel.moveMode
          ? Text(r.studentName, style: AppText.label)
          : TextBeside(
              text: r.studentName,
              style: AppText.label,
              side: Text(
                r.paidWords,
                key: Key('entry-paid-${r.id}'),
                style: AppText.label.copyWith(color: r.paid ? AppColors.textSuccess : AppColors.textWarning),
              ),
              sideWidth: widestTextIn(context, [r.paidWords], AppText.label),
            ),
      subtitle: Text('${r.levelName} · ${r.slotLabel}', style: AppText.secondary),
      onTap: viewModel.moveMode
          ? (movable ? () => viewModel.toggleMoveSelection(r.id) : null)
          : () => Navigator.of(context).pushNamed(Routes.student(r.studentId)),
      onLongPress: movable ? () => viewModel.toggleMoveSelection(r.id) : null,
      trailing: viewModel.moveMode || !(movable || r.canWithdraw(competition))
          ? null
          : PopupMenuButton<_EntryAction>(
              key: Key('entry-menu-${r.id}'),
              onSelected: (action) => switch (action) {
                _EntryAction.move => _moveSlot(context, viewModel, competition, r),
                _EntryAction.withdraw => _withdraw(context, viewModel, r),
              },
              itemBuilder: (_) => [
                if (movable)
                  PopupMenuItem(
                    value: _EntryAction.move,
                    key: Key('entry-move-${r.id}'),
                    child: const Text('Change exam time'),
                  ),
                // Paid entries can't be withdrawn.
                if (r.canWithdraw(competition))
                  PopupMenuItem(
                    value: _EntryAction.withdraw,
                    key: Key('entry-withdraw-${r.id}'),
                    child: const Text('Remove from competition'),
                  ),
              ],
            ),
    );
  }
}

class _BulkMoveBar extends StatelessWidget {
  const _BulkMoveBar({required this.viewModel, required this.competition});

  final CompetitionViewModel viewModel;
  final Competition competition;

  @override
  Widget build(BuildContext context) {
    final count = viewModel.selectedForMove.length;
    return Container(
      key: const Key('competition-move-bar'),
      padding: const EdgeInsets.fromLTRB(AppSizes.space2, AppSizes.space1, AppSizes.space2, AppSizes.space2),
      decoration: BoxDecoration(
        color: AppColors.bgBrandSubtle,
        border: Border.all(color: AppColors.bgBrandMuted),
        borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
      ),
      // Two lines: on one, a 360 px phone has no room for how many are selected.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('competition-move-cancel'),
                tooltip: 'Cancel',
                icon: const Icon(Icons.close),
                onPressed: viewModel.clearMoveSelection,
              ),
              Expanded(child: Text('$count selected', style: AppText.label)),
              TextButton(
                key: const Key('competition-move-select-all'),
                onPressed: viewModel.selectAllMovable,
                child: const Text('Select all'),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space1),
          FilledButton(
            key: const Key('competition-move-apply'),
            onPressed: count == 0 ? null : () => _moveSelectedSlots(context, viewModel, competition),
            child: const Text('Change time'),
          ),
        ],
      ),
    );
  }
}

/// A slot picker as a bottom sheet (#133): many choices read better there
/// than in a dialog. Returns the hour picked, or null when closed.
Future<int?> _pickSlot(
  BuildContext context, {
  required Key sheetKey,
  required String title,
  required List<CompetitionSlot> slots,
  required String keyPrefix,
}) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: ListView(
        key: sheetKey,
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space2),
            child: Text(title, style: AppText.heading),
          ),
          for (final s in slots)
            ListTile(
              key: Key('$keyPrefix-${s.hour}'),
              title: Text(s.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pop(s.hour),
            ),
        ],
      ),
    ),
  );
}

Future<void> _moveSelectedSlots(
  BuildContext context,
  CompetitionViewModel viewModel,
  Competition competition,
) async {
  final ids = viewModel.selectedForMove.toList();
  final hour = await _pickSlot(
    context,
    sheetKey: const Key('bulk-move-slot-dialog'),
    title: 'New exam time for ${ids.length} ${ids.length == 1 ? 'student' : 'students'}',
    slots: competition.slots,
    keyPrefix: 'bulk-move-to',
  );
  if (hour == null || !context.mounted) return;
  await runAndReport1(
    context,
    viewModel.moveSlots,
    (registrationIds: ids, slot: hour),
    success: (moved) => moved == 0
        ? 'These students already have that exam time.'
        : 'Exam time changed for $moved ${moved == 1 ? 'student' : 'students'}.',
  );
}

Future<void> _moveSlot(
  BuildContext context,
  CompetitionViewModel viewModel,
  Competition competition,
  Registration r,
) async {
  final hour = await _pickSlot(
    context,
    sheetKey: const Key('move-slot-dialog'),
    title: 'New exam time for ${r.studentName}',
    slots: [for (final s in competition.slots) if (s.hour != r.slot) s],
    keyPrefix: 'move-to',
  );
  if (hour == null || !context.mounted) return;
  await runAndReport1(
    context,
    viewModel.moveSlot,
    (registrationId: r.id, slot: hour),
    success: (_) => 'Exam time changed for ${r.studentName}.',
  );
}

Future<void> _withdraw(BuildContext context, CompetitionViewModel viewModel, Registration r) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Remove ${r.studentName} from this competition?'),
      content: const Text('Their seat is given back.'),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          key: const Key('withdraw-confirm'),
          style: dialogButtonStyle(danger: true),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );
  if (sure != true || !context.mounted) return;
  await runAndReport1(
    context,
    viewModel.withdraw,
    r.id,
    success: (_) => '${r.studentName} is removed from the competition.',
  );
}

/// Pay (#15): choose which unpaid entries, see the total, then the Razorpay
/// link opens over the app and Waiting for payment shows.
Future<void> _pay(BuildContext context, CompetitionViewModel viewModel, Competition competition) async {
  final chosen = await showModalBottomSheet<List<int>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PaySheet(unpaid: viewModel.unpaid, competition: competition),
  );
  if (chosen == null || chosen.isEmpty || !context.mounted) return;
  final link = await runAndReport1(context, viewModel.pay, chosen);
  if (link != null && context.mounted) {
    await showPayment(context, link.paymentId, keepScreen: true);
  }
}

class _PaySheet extends StatefulWidget {
  const _PaySheet({required this.unpaid, required this.competition});

  final List<Registration> unpaid;
  final Competition competition;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  late final Set<int> _chosen = {for (final r in widget.unpaid) r.id};

  @override
  Widget build(BuildContext context) {
    final total = widget.competition.feeTotal(_chosen.length);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          key: const Key('pay-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Pay for students', style: AppText.heading),
            // The names scroll, so Pay stays in reach however many there are.
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  for (final r in widget.unpaid)
                    CheckboxListTile(
                      key: Key('pay-entry-${r.id}'),
                      contentPadding: EdgeInsets.zero,
                      value: _chosen.contains(r.id),
                      onChanged: (_) =>
                          setState(() => _chosen.contains(r.id) ? _chosen.remove(r.id) : _chosen.add(r.id)),
                      title: Text(r.studentName),
                      subtitle: Text(r.slotLabel),
                    ),
                ],
              ),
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
