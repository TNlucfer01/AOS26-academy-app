// AOS26: A-11 Register students (ticket #14): level chips, ticks (already
// registered students greyed out), one slot for all with a change per
// student, fee x count, then Register and pay or Pay later (#15), or Register
// at fee 0. When seats run out the server's words say how many are left, so
// some can be unticked.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/competition.dart';
import '../../../routing/routes.dart';
import '../../../utils/money.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/info_row.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/step_bar.dart';
import '../../core/ui/step_flow.dart';
import '../view_models/register_students_viewmodel.dart';

class RegisterStudentsScreen extends StatelessWidget {
  const RegisterStudentsScreen({super.key, required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  Future<void> _register(BuildContext context, {required bool payNow}) async {
    if (payNow) {
      // One last look at the count and total before seats are taken and the payment link opens.
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('register-pay-confirm-dialog'),
          title: const Text('Register and pay?'),
          content: Text(
            '${plural(viewModel.count, 'student')} · ${formatRupees(viewModel.totalPaise)} in total.\n'
            'The payment link opens next.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            FilledButton(
              key: const Key('register-pay-confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Pay ${formatRupees(viewModel.totalPaise)}'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
    }
    await viewModel.register.execute();
    if (!context.mounted) return;
    final saved = viewModel.register.result;
    if (saved is! Ok<RegisterResult>) return;
    final value = saved.value;
    final who = '${plural(value.count, 'student')} registered.';
    final navigator = Navigator.of(context);
    if (payNow && !value.free) {
      await viewModel.pay.execute(value.registrationIds);
      if (viewModel.pay.result case Ok(value: final link)) {
        await navigator.pushReplacementNamed(Routes.payment(link.paymentId));
        return;
      }
      // Registered, but the link didn't open: they can pay from the competition.
      if (context.mounted) {
        showMessage(context, '$who ${viewModel.payError ?? ''} You can pay from the competition.');
      }
      navigator.pop(value);
      return;
    }
    showMessage(context, value.unpaidNote == null ? who : '$who ${value.unpaidNote}');
    navigator.pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.register, viewModel.pay]),
      builder: (context, _) {
        final competition = viewModel.competition;
        // #117: X leaves; picks not yet registered ask "Discard this draft?" first.
        bool unsaved() => viewModel.count > 0 && !viewModel.register.completed;
        return StepFlowBackGuard(
          unsaved: unsaved,
          child: Scaffold(
          appBar: AppBar(
            leading: StepFlowCloseButton(unsaved: unsaved),
            title: const Text('Register students'),
            bottom: competition == null
                ? null
                : StepBar(
                    names: const ['Level and slot', 'Students', 'Pay'],
                    current: viewModel.step,
                  ),
          ),
          body: competition == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('register-retry'),
                  onRetry: viewModel.load.execute,
                )
              : switch (viewModel.step) {
                  0 => _StepLevelAndSlot(viewModel: viewModel),
                  1 => _StepStudents(viewModel: viewModel),
                  _ => _StepPay(
                      viewModel: viewModel,
                      competition: competition,
                      onRegister: (payNow) => _register(context, payNow: payNow),
                    ),
                },
          ),
        );
      },
    );
  }
}

class _StepLevelAndSlot extends StatelessWidget {
  const _StepLevelAndSlot({required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              _LevelChips(viewModel: viewModel),
              const SizedBox(height: AppSizes.space4),
              _SlotForAll(viewModel: viewModel),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.bgSurface,
            border: Border(top: BorderSide(color: AppColors.borderSubtle)),
          ),
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space4),
          child: SafeArea(
            top: false,
            child: FilledButton(
              key: const Key('register-next'),
              onPressed: viewModel.nextStep,
              child: const Text('Next'),
            ),
          ),
        ),
      ],
    );
  }
}

class _StepStudents extends StatelessWidget {
  const _StepStudents({required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final competition = viewModel.competition;
    final count = viewModel.count;
    final perStudent = competition == null || viewModel.free
        ? 'Free'
        : '${formatRupees(competition.feePerStudentPaise)} each';
    final nextLabel = count == 0 || viewModel.free
        ? 'Next'
        : 'Next: pay ${formatRupees(viewModel.totalPaise)}';
    final currentSlot = viewModel.slots.where((s) => s.hour == viewModel.slotForAll).firstOrNull;
    final shortSlot = currentSlot == null ? 'Slot' : _shortTime(currentSlot.label);
    final pickedLevel = viewModel.levelChoices.where((c) => c.value == viewModel.level).firstOrNull;
    final levelLabel = pickedLevel?.words ?? 'All levels';

    Widget dropdownPill({
      required Key key,
      required String label,
      required List<PopupMenuEntry<Object?>> items,
      required void Function(Object?) onPick,
    }) =>
        PopupMenuButton<Object?>(
          key: key,
          onSelected: onPick,
          itemBuilder: (_) => items,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space3),
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              border: Border.all(color: Palette.slate300),
              borderRadius: BorderRadius.circular(AppSizes.radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: AppText.secondary.copyWith(fontWeight: FontWeight.w500, color: AppColors.textPrimary),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space2),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: AppSizes.space2,
              runSpacing: AppSizes.space2,
              children: [
                dropdownPill(
                  key: const Key('register-step2-level'),
                  label: levelLabel,
                  items: [
                    const PopupMenuItem<Object?>(value: -1, child: Text('All levels')),
                    for (final c in viewModel.levelChoices)
                      PopupMenuItem<Object?>(value: c.value, child: Text(c.words)),
                  ],
                  onPick: (v) {
                    final picked = v as int?;
                    if (picked == -1) {
                      if (viewModel.level != null) viewModel.chooseLevel(viewModel.level);
                    } else if (picked != viewModel.level) {
                      viewModel.chooseLevel(picked);
                    }
                  },
                ),
                dropdownPill(
                  key: const Key('register-step2-slot'),
                  label: 'Slot $shortSlot for everyone',
                  items: [
                    for (final s in viewModel.slots)
                      PopupMenuItem<Object?>(value: s.hour, child: Text(s.label)),
                  ],
                  onPick: (v) {
                    if (v is int) viewModel.chooseSlotForAll(v);
                  },
                ),
              ],
            ),
          ),
        ),
        SearchBox(
          fieldKey: const Key('register-search'),
          clearKey: const Key('register-search-clear'),
          hintText: 'Search name or roll no',
          value: viewModel.searchQuery,
          onChanged: viewModel.search,
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space2),
        ),
        const Divider(),
        Expanded(child: _StudentList(viewModel: viewModel)),
        Container(
          decoration: const BoxDecoration(
            color: AppColors.bgSurface,
            border: Border(top: BorderSide(color: AppColors.borderSubtle)),
          ),
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, AppSizes.space4),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: plural(count, 'student'),
                        style: AppText.label.copyWith(color: AppColors.textPrimary),
                      ),
                      TextSpan(
                        text: ' · $perStudent',
                        style: AppText.secondary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSizes.space2),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('register-back'),
                        onPressed: viewModel.previousStep,
                        child: const Text('Back'),
                      ),
                    ),
                    const SizedBox(width: AppSizes.space3),
                    Expanded(
                      child: FilledButton(
                        key: const Key('register-next'),
                        onPressed: count > 0 ? viewModel.nextStep : null,
                        child: Text(nextLabel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Shortens "09:00–10:00" to "9:00" to match page 26 of the design PDF.
String _shortTime(String slotLabel) {
  final start = slotLabel.split('–').first.trim();
  return start.startsWith('0') && start.length > 1 ? start.substring(1) : start;
}

class _StepPay extends StatelessWidget {
  const _StepPay({required this.viewModel, required this.competition, required this.onRegister});

  final RegisterStudentsViewModel viewModel;
  final Competition competition;
  final void Function(bool payNow) onRegister;

  @override
  Widget build(BuildContext context) {
    final picked = viewModel.selectedStudents;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(competition.name, style: AppText.heading),
                    const SizedBox(height: AppSizes.space2),
                    for (final s in picked) ...[
                      Row(
                        children: [
                          Expanded(child: Text(s.name, style: AppText.body)),
                          Text(
                            '${s.levelName} · ${viewModel.slots.where((sl) => sl.hour == viewModel.slotOf(s.id)).firstOrNull?.label ?? ''}',
                            style: AppText.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.space1),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        _Footer(
          viewModel: viewModel,
          competition: competition,
          onRegister: onRegister,
          onBack: viewModel.previousStep,
        ),
      ],
    );
  }
}

class _SlotForAll extends StatelessWidget {
  const _SlotForAll({required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      key: const Key('register-slot-all'),
      initialValue: viewModel.slotForAll,
      decoration: const InputDecoration(labelText: 'Slot for everyone'),
      items: [
        for (final s in viewModel.slots) DropdownMenuItem(value: s.hour, child: Text(s.label)),
      ],
      onChanged: (hour) {
        if (hour != null) viewModel.chooseSlotForAll(hour);
      },
    );
  }
}

class _LevelChips extends StatelessWidget {
  const _LevelChips({required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return LevelChipBar(
      choices: viewModel.levelChoices,
      selected: viewModel.level,
      keyPrefix: 'register-level',
      onSelected: viewModel.chooseLevel,
      padding: EdgeInsets.zero,
    );
  }
}

class _StudentList extends StatelessWidget {
  const _StudentList({required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final students = viewModel.students;
    if (students.isEmpty) {
      final query = viewModel.searchQuery.trim();
      if (query.isNotEmpty) {
        return NoSearchMatches(query: query, onClear: () => viewModel.search(''));
      }
      return const Center(
        child: Text('No active students at this level.', key: Key('register-empty'), style: AppText.secondary),
      );
    }
    return ListView.separated(
      itemCount: students.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, i) {
        final s = students[i];
        final ticked = viewModel.isTicked(s.id);
        if (s.registered) {
          return Material(
            color: AppColors.bgSurface,
            child: Padding(
              key: Key('register-student-${s.id}'),
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space3),
              child: Row(
                children: [
                  const SizedBox(
                    width: 24,
                    child: Icon(Icons.check, size: 20, color: AppColors.textSuccess),
                  ),
                  const SizedBox(width: AppSizes.space3),
                  Expanded(
                    child: Text(s.name, style: AppText.label.copyWith(color: AppColors.textPrimary)),
                  ),
                  const StatusBadge(words: 'Registered', tone: BadgeTone.success),
                ],
              ),
            ),
          );
        }
        return Material(
          color: AppColors.bgSurface,
          child: InkWell(
            key: Key('register-student-${s.id}'),
            onTap: () => viewModel.toggle(s),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space2),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: ticked,
                      onChanged: (_) => viewModel.toggle(s),
                    ),
                  ),
                  const SizedBox(width: AppSizes.space3),
                  Expanded(
                    child: Text(s.name, style: AppText.label.copyWith(color: AppColors.textPrimary)),
                  ),
                  if (ticked)
                    DropdownButton<int>(
                      key: Key('register-slot-${s.id}'),
                      value: viewModel.slotOf(s.id),
                      underline: const SizedBox.shrink(),
                      iconSize: 0,
                      style: AppText.secondary,
                      items: [
                        for (final slot in viewModel.slots)
                          DropdownMenuItem(value: slot.hour, child: Text(_shortTime(slot.label))),
                      ],
                      onChanged: (hour) {
                        if (hour != null) viewModel.chooseSlotFor(s.id, hour);
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.viewModel,
    required this.competition,
    required this.onRegister,
    required this.onBack,
  });

  final RegisterStudentsViewModel viewModel;
  final Competition competition;
  final void Function(bool payNow) onRegister;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final count = viewModel.count;
    final students = plural(count, 'student');
    final cost = viewModel.free
        ? 'Free'
        : '${formatRupees(competition.feePerStudentPaise)} x $count = ${formatRupees(viewModel.totalPaise)}';
    final error = viewModel.registerError;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.space4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null) ...[
                Text(
                  error.message,
                  key: const Key('register-error'),
                  style: AppText.secondary.copyWith(color: AppColors.textDanger),
                ),
                const SizedBox(height: AppSizes.space2),
              ],
              Text('$students · $cost', key: const Key('register-total'), style: AppText.label),
              Text(
                '${competition.seatsLeft} seats left',
                key: const Key('register-seats-left'),
                style: AppText.secondary,
              ),
              const SizedBox(height: AppSizes.space3),
              if (viewModel.free)
                FilledButton(
                  key: const Key('register-save'),
                  onPressed: viewModel.canRegister ? () => onRegister(false) : null,
                  child: BusyLabel(busy: viewModel.register.running, label: 'Register'),
                )
              else ...[
                FilledButton(
                  key: const Key('register-pay'),
                  onPressed: viewModel.canRegister && !viewModel.pay.running ? () => onRegister(true) : null,
                  child: BusyLabel(
                    busy: viewModel.register.running || viewModel.pay.running,
                    // No "₹0" before anyone is picked.
                    label: count == 0 ? 'Register and pay' : 'Register and pay ${formatRupees(viewModel.totalPaise)}',
                  ),
                ),
                const SizedBox(height: AppSizes.space2),
                OutlinedButton(
                  key: const Key('register-save'),
                  onPressed: viewModel.canRegister && !viewModel.pay.running ? () => onRegister(false) : null,
                  child: const Text('Pay later'),
                ),
              ],
              const SizedBox(height: AppSizes.space2),
              TextButton(
                key: const Key('register-back'),
                onPressed: viewModel.register.running || viewModel.pay.running ? null : onBack,
                child: const Text('Back to students'),
              ),
              if (!viewModel.free) ...[
                const SizedBox(height: AppSizes.space1),
                const Text(
                  'Unpaid entries are removed when the first slot opens.',
                  style: AppText.secondary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
