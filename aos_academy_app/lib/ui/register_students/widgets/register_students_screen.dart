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
import '../../core/ui/busy_label.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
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
          ),
          body: competition == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('register-retry'),
                  onRetry: viewModel.load.execute,
                )
              : Column(
                  children: [
                    _SlotForAll(viewModel: viewModel),
                    SearchBox(
                      fieldKey: const Key('register-search'),
                      clearKey: const Key('register-search-clear'),
                      hintText: 'Search name or roll no',
                      value: viewModel.searchQuery,
                      onChanged: viewModel.search,
                    ),
                    _LevelChips(viewModel: viewModel),
                    const Divider(),
                    Expanded(child: _StudentList(viewModel: viewModel)),
                    _Footer(
                      viewModel: viewModel,
                      competition: competition,
                      onRegister: (payNow) => _register(context, payNow: payNow),
                    ),
                  ],
                ),
          ),
        );
      },
    );
  }
}

class _SlotForAll extends StatelessWidget {
  const _SlotForAll({required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, 0),
      child: DropdownButtonFormField<int>(
        key: const Key('register-slot-all'),
        initialValue: viewModel.slotForAll,
        decoration: const InputDecoration(labelText: 'Slot for everyone'),
        items: [
          for (final s in viewModel.slots) DropdownMenuItem(value: s.hour, child: Text(s.label)),
        ],
        onChanged: (hour) {
          if (hour != null) viewModel.chooseSlotForAll(hour);
        },
      ),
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
        return CheckboxListTile(
          key: Key('register-student-${s.id}'),
          value: s.registered || ticked,
          enabled: !s.registered,
          onChanged: s.registered ? null : (_) => viewModel.toggle(s),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(s.name, style: AppText.label),
          subtitle: Text(
            s.registered ? '${s.levelName} · Registered' : s.levelName,
            style: AppText.secondary,
          ),
          secondary: ticked
              ? DropdownButton<int>(
                  key: Key('register-slot-${s.id}'),
                  value: viewModel.slotOf(s.id),
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final slot in viewModel.slots)
                      DropdownMenuItem(value: slot.hour, child: Text(slot.label.split('–').first)),
                  ],
                  onChanged: (hour) {
                    if (hour != null) viewModel.chooseSlotFor(s.id, hour);
                  },
                )
              : null,
        );
      },
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.viewModel, required this.competition, required this.onRegister});

  final RegisterStudentsViewModel viewModel;
  final Competition competition;
  final void Function(bool payNow) onRegister;

  @override
  Widget build(BuildContext context) {
    final count = viewModel.count;
    final students = plural(count, 'student');
    final cost = viewModel.free
        ? 'Free'
        : '${formatRupees(competition.feePerStudentPaise)} x $count = ${formatRupees(viewModel.totalPaise)}';
    final error = viewModel.registerError;
    return SafeArea(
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
    );
  }
}
