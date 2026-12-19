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
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/error_message.dart';
import '../view_models/register_students_viewmodel.dart';

class RegisterStudentsScreen extends StatelessWidget {
  const RegisterStudentsScreen({super.key, required this.viewModel});

  final RegisterStudentsViewModel viewModel;

  Future<void> _register(BuildContext context, {required bool payNow}) async {
    await viewModel.register.execute();
    if (!context.mounted) return;
    final saved = viewModel.register.result;
    if (saved is! Ok<RegisterResult>) return;
    final value = saved.value;
    final who = value.count == 1 ? '1 student registered.' : '${value.count} students registered.';
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (payNow && !value.free) {
      await viewModel.pay.execute(value.registrationIds);
      if (viewModel.pay.result case Ok(value: final link)) {
        await navigator.pushReplacementNamed(Routes.payment, arguments: link.paymentId);
        return;
      }
      // Registered, but the link didn't open: they can pay from the competition.
      messenger.showSnackBar(
        SnackBar(content: Text('$who ${viewModel.payError ?? ''} You can pay from the competition.')),
      );
      navigator.pop(value);
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(value.unpaidNote == null ? who : '$who ${value.unpaidNote}')));
    navigator.pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.register, viewModel.pay]),
      builder: (context, _) {
        final competition = viewModel.competition;
        return Scaffold(
          appBar: AppBar(title: const Text('Register students')),
          body: competition == null
              ? (viewModel.load.running
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(AppSizes.space6),
                      child: Center(
                        child: ErrorMessage(
                          message: viewModel.loadError ?? 'Something went wrong. Please try again.',
                          retryKey: const Key('register-retry'),
                          onRetry: viewModel.load.execute,
                        ),
                      ),
                    ))
              : Column(
                  children: [
                    _SlotForAll(viewModel: viewModel),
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
    return SizedBox(
      height: AppSizes.buttonHeight,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
        children: [
          for (final level in viewModel.levelChoices) ...[
            FilterChip(
              key: Key('register-level-${level.value}'),
              label: Text(level.words),
              selected: viewModel.level == level.value,
              onSelected: (_) => viewModel.chooseLevel(level.value),
            ),
            const SizedBox(width: AppSizes.space2),
          ],
        ],
      ),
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
    final students = count == 1 ? '1 student' : '$count students';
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
                  label: 'Register and pay ${formatRupees(viewModel.totalPaise)}',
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
