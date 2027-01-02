// AOS26: A-11 New assessment (ticket #16), steps 1 to 3 and Save as draft,
// and step 4, review and Send (#17).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/assessment.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/filter_menu_button.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/ist_date_time_picker.dart';
import '../../core/ui/level_filter_button.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/step_flow.dart';
import '../../core/ui/warning_box.dart';
import '../../core/ui/step_bar.dart';
import '../view_models/new_assessment_viewmodel.dart';

class NewAssessmentScreen extends StatelessWidget {
  const NewAssessmentScreen({super.key, required this.viewModel});

  final NewAssessmentViewModel viewModel;

  Future<void> _saveDraft(BuildContext context) async {
    await viewModel.saveDraft.execute();
    if (!context.mounted) return;
    if (viewModel.saveDraft.result case Ok(:final value)) {
      // Something was typed while it was being saved: stay, so it can be saved too.
      if (viewModel.hasUnsavedChanges) {
        showMessage(context, '${value.name} is saved as a draft, but not your last change. Save it again.');
        return;
      }
      showMessage(context, '${value.name} is saved as a draft.');
      Navigator.of(context).pop();
    }
  }

  Future<void> _send(BuildContext context) async {
    await viewModel.send.execute();
    if (!context.mounted) return;
    if (viewModel.send.result case Ok(:final value)) {
      final parents = value.messagesSent > 0
          ? 'Parents get a message with the link.'
          : 'No message went to the parents, so please tell them.';
      showMessage(context, '${value.assessment.name} is sent. $parents');
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.saveDraft, viewModel.send]),
      builder: (context, _) {
        final form = viewModel.form;
        final step = viewModel.step;
        // #117: X leaves the whole flow; Back (the button, or the phone's or
        // browser's) goes one step back.
        return StepFlowBackGuard(
          unsaved: () => viewModel.hasUnsavedChanges,
          hasEarlierStep: () => viewModel.step > 0,
          onStepBack: viewModel.back,
          child: Scaffold(
          appBar: AppBar(
            leading: StepFlowCloseButton(unsaved: () => viewModel.hasUnsavedChanges),
            title: const HeaderTitle('New test', key: Key('new-step')),
            bottom: StepBar(names: newAssessmentSteps, current: step, textScaler: MediaQuery.textScalerOf(context)),
          ),
          body: form == null
              ? AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('new-retry'),
                  onRetry: viewModel.load.execute,
                )
              : Column(
                  children: [
                    Expanded(
                      child: switch (step) {
                        0 => _Details(viewModel: viewModel),
                        1 => _Students(viewModel: viewModel),
                        2 => _Counts(viewModel: viewModel),
                        _ => _Review(viewModel: viewModel),
                      },
                    ),
                    _Footer(
                      viewModel: viewModel,
                      onSaveDraft: () => _saveDraft(context),
                      onSend: () => _send(context),
                    ),
                  ],
                ),
          ),
        );
      },
    );
  }
}

class _Details extends StatefulWidget {
  const _Details({required this.viewModel});

  final NewAssessmentViewModel viewModel;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  late final _name = TextEditingController(text: widget.viewModel.name);
  late final _minutes = TextEditingController(text: '${widget.viewModel.timeLimitMinutes}');

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _pickEnd() async {
    final vm = widget.viewModel;
    final next = await pickIstDateTime(context, vm.endsAt);
    if (next == null || !mounted) return;
    vm.endsAt = next;
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListView(
      padding: const EdgeInsets.all(AppSizes.space4),
      children: [
        TextField(
          key: const Key('new-name'),
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 80,
          onChanged: (v) => vm.name = v,
          decoration: InputDecoration(labelText: 'Name', hintText: 'Weekly 14', errorText: vm.fieldError('name')),
        ),
        const SizedBox(height: AppSizes.space3),
        TextField(
          key: const Key('new-minutes'),
          controller: _minutes,
          keyboardType: TextInputType.number,
          // Blank or non-numbers count as 0, so Next stays off until the box holds a positive number.
          onChanged: (v) => vm.timeLimitMinutes = int.tryParse(v.trim()) ?? 0,
          decoration: InputDecoration(
            labelText: 'Minutes',
            helperText: 'The time limit for everyone.',
            errorText: vm.timeLimitMinutes > 0 ? vm.fieldError('timeLimitMinutes') : 'Enter a number of minutes above 0',
          ),
        ),
        const SizedBox(height: AppSizes.space3),
        ListTile(
          key: const Key('new-ends'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Ends', style: AppText.label),
          subtitle: Text(
            vm.fieldError('endsAt') ?? formatDayTime(vm.endsAt),
            key: const Key('new-ends-at'),
            style: vm.fieldError('endsAt') == null
                ? AppText.secondary
                : AppText.secondary.copyWith(color: AppColors.textDanger),
          ),
          trailing: TextButton(key: const Key('new-ends-change'), onPressed: _pickEnd, child: const Text('Change')),
        ),
        const Text('It ends by itself at the end time.', style: AppText.secondary),
      ],
    );
  }
}

class _Students extends StatelessWidget {
  const _Students({required this.viewModel});

  final NewAssessmentViewModel viewModel;

  /// The screen height, at normal text size, that fits the search and the list.
  static const _roomyHeight = 600.0;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final students = vm.students;
    final top = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, 0),
          // How many are picked sits in the bottom bar, as in the design.
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                key: const Key('new-pick-all'),
                onPressed: students.isEmpty ? null : vm.toggleAllShown,
                child: const Text('Select all shown'),
              ),
            ],
          ),
        ),
        if (vm.fieldError('studentIds') != null)
          Text(
            vm.fieldError('studentIds')!,
            style: AppText.secondary.copyWith(color: AppColors.textDanger),
          ),
        SearchBox(
          fieldKey: const Key('new-search'),
          clearKey: const Key('new-search-clear'),
          hintText: 'Search name or roll number',
          value: vm.searchQuery,
          onChanged: vm.search,
        ),
        FilterBar(
          children: [
            if (vm.levelChoices.isNotEmpty)
              LevelFilterButton(
                choices: vm.levelChoices,
                selected: vm.levelFilter,
                keyPrefix: 'new-level',
                onSelected: vm.chooseLevel,
              ),
          ],
        ),
        const Divider(),
      ],
    );
    // The search stays put above the list, unless the screen is too short for
    // both (on its side, or with large text): then it all scrolls.
    final roomy = MediaQuery.sizeOf(context).height >= MediaQuery.textScalerOf(context).scale(_roomyHeight);
    return CustomScrollView(
      slivers: [
        if (roomy)
          PinnedHeaderSliver(child: ColoredBox(color: AppColors.bgPage, child: top))
        else
          SliverToBoxAdapter(child: top),
        if (students.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: vm.searchQuery.trim().isNotEmpty
                ? NoSearchMatches(query: vm.searchQuery.trim(), onClear: () => vm.search(''))
                : const Center(
                    child: Text('No active students at this level.', style: AppText.secondary),
                  ),
          )
        else
          SliverList.builder(
            itemCount: students.length,
            itemBuilder: (context, i) {
              final s = students[i];
              return CheckboxListTile(
                key: Key('new-student-${s.id}'),
                value: vm.picked.contains(s.id),
                onChanged: (_) => vm.toggle(s.id),
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(s.name, style: AppText.label),
                subtitle: Text(s.levelName, style: AppText.secondary),
              );
            },
          ),
      ],
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts({required this.viewModel});

  final NewAssessmentViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    return ListView(
      padding: const EdgeInsets.all(AppSizes.space4),
      children: [
        const Text('Questions', style: AppText.heading),
        const SizedBox(height: AppSizes.space2),
        for (final l in vm.levels) ...[
          Text(
            '${l.levelName} · ${plural(l.students, 'student')}',
            key: Key('new-counts-level-${l.level}'),
            style: AppText.label,
          ),
          if (vm.fieldError('countsByLevel.${l.level}') != null)
            Text(
              vm.fieldError('countsByLevel.${l.level}')!,
              style: AppText.secondary.copyWith(color: AppColors.textDanger),
            ),
          for (final type in vm.typesOf(l.level))
            _CountBox(viewModel: vm, level: l.level, type: type),
          const SizedBox(height: AppSizes.space3),
        ],
        const Text('Each level starts from its usual mix. Change any number.', style: AppText.secondary),
      ],
    );
  }
}

class _CountBox extends StatefulWidget {
  const _CountBox({required this.viewModel, required this.level, required this.type});

  final NewAssessmentViewModel viewModel;
  final int level;
  final String type;

  @override
  State<_CountBox> createState() => _CountBoxState();
}

class _CountBoxState extends State<_CountBox> {
  late final _controller = TextEditingController(text: '${_value()}');

  int _value() {
    final c = widget.viewModel.countsFor(widget.level);
    return switch (widget.type) {
      QuestionTypes.multiply => c.multiply,
      QuestionTypes.divide => c.divide,
      _ => c.addSub,
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final field = 'countsByLevel.${widget.level}.${widget.type}';
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.space2),
      child: TextField(
        key: Key('new-count-${widget.level}-${widget.type}'),
        controller: _controller,
        keyboardType: TextInputType.number,
        onChanged: (v) => widget.viewModel.setCount(widget.level, widget.type, int.tryParse(v.trim()) ?? 0),
        decoration: InputDecoration(
          labelText: QuestionTypes.words[widget.type],
          errorText: widget.viewModel.fieldError(field),
        ),
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.viewModel});

  final NewAssessmentViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final levels = vm.levels;
    final missing = vm.missingCredits;
    return ListView(
      padding: const EdgeInsets.all(AppSizes.space4),
      children: [
        // A new test opens here (AD-40), so each part has its own way to change it.
        _ReviewPart(
          changeKey: const Key('review-change-details'),
          changes: newAssessmentSteps[0],
          onChange: () => vm.goTo(0),
          children: [
            Text(
              '${vm.name.trim()} · ${vm.timeLimitMinutes} min',
              key: const Key('review-title'),
              style: AppText.heading,
            ),
            Text('Ends ${formatDayTime(vm.endsAt)}', style: AppText.secondary),
          ],
        ),
        const SizedBox(height: AppSizes.space2),
        _ReviewPart(
          changeKey: const Key('review-change-students'),
          changes: newAssessmentSteps[1],
          onChange: () => vm.goTo(1),
          children: [
            Text(
              '${plural(vm.creditsNeeded, 'student')} · '
              '${levels.map((l) => l.levelName).join(', ')}',
              key: const Key('review-students'),
              style: AppText.body,
            ),
          ],
        ),
        const SizedBox(height: AppSizes.space2),
        _ReviewPart(
          changeKey: const Key('review-change-questions'),
          changes: newAssessmentSteps[2],
          onChange: () => vm.goTo(2),
          children: [
            for (final l in levels)
              Text(
                '${l.levelName}: ${vm.countsFor(l.level).total} questions',
                key: Key('review-level-${l.level}'),
                style: AppText.body,
              ),
          ],
        ),
        const SizedBox(height: AppSizes.space4),
        if (missing > 0)
          WarningBox(
            key: const Key('review-short'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'You need ${plural(vm.creditsNeeded, 'credit')} and have ${vm.creditsLeft}. '
                  '${plural(missing, 'credit')} ${missing == 1 ? 'is' : 'are'} missing.',
                  style: AppText.body.copyWith(color: AppColors.textWarningStrong),
                ),
                const SizedBox(height: AppSizes.space3),
                Wrap(
                  spacing: AppSizes.space2,
                  runSpacing: AppSizes.space2,
                  children: [
                    OutlinedButton(
                      key: const Key('review-remove-students'),
                      onPressed: vm.removeStudents,
                      child: const Text('Remove students'),
                    ),
                    OutlinedButton(
                      key: const Key('review-buy-addon'),
                      onPressed: () async {
                        await Navigator.of(context).pushNamed(Routes.addons);
                        await vm.refreshCredits();
                      },
                      child: const Text('Buy extras'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          Text(
            'This will use ${vm.creditsNeeded} of your ${plural(vm.creditsLeft, 'credit')}. '
            "You get back the credits of students who don't take it.\n"
            'Each parent gets a message with the test name, end time and a link to the Student app.',
            key: const Key('review-credits'),
            style: AppText.secondary,
          ),
      ],
    );
  }
}

/// One part of the review, with Change beside it.
class _ReviewPart extends StatelessWidget {
  const _ReviewPart({
    required this.changeKey,
    required this.changes,
    required this.onChange,
    required this.children,
  });

  final Key changeKey;

  /// The step it opens, for screen readers ("Change students").
  final String changes;
  final VoidCallback onChange;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children)),
        TextButton(
          key: changeKey,
          onPressed: onChange,
          child: Text('Change', semanticsLabel: 'Change ${changes.toLowerCase()}'),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.viewModel, required this.onSaveDraft, required this.onSend});

  final NewAssessmentViewModel viewModel;
  final VoidCallback onSaveDraft;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final refusal = vm.refusal;
    final lastStep = vm.step == NewAssessmentViewModel.stepCount - 1;
    final onItsSide = MediaQuery.orientationOf(context) == Orientation.landscape;
    final saveDraft = vm.step < 2
        ? null
        : OutlinedButton(
            key: const Key('new-save-draft'),
            onPressed: vm.canSaveDraft && !vm.busy ? onSaveDraft : null,
            child: BusyLabel(busy: vm.saveDraft.running, label: 'Save as draft'),
          );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A refusal with no field, like an ended plan: its words and Renew.
            if (refusal != null) ...[
              RefusalPanel(refusal: refusal),
              const SizedBox(height: AppSizes.space2),
            ],
            // Step 2: how many are picked, over Back and Next, as in the design.
            if (vm.step == 1) ...[
              Text(
                '${vm.picked.length} selected · ${plural(vm.creditsLeft, 'credit')} left',
                key: const Key('new-picked'),
                style: AppText.label,
              ),
              const SizedBox(height: AppSizes.space2),
            ],
            // Why Next is off, until it is on.
            if (vm.missingWords case final words?) ...[
              Text(words, key: const Key('new-missing'), style: AppText.secondary),
              const SizedBox(height: AppSizes.space2),
            ],
            // Back and Next side by side, Next naming the step it opens (#133).
            // On its side the phone is short, so Save as draft joins them (#245).
            Row(
              children: [
                if (vm.step > 0) ...[
                  // #117: the in-flow Back goes one step back; X in the app bar leaves.
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('new-back'),
                      onPressed: vm.busy ? null : vm.back,
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: AppSizes.space2),
                ],
                if (saveDraft != null && onItsSide) ...[
                  Expanded(child: saveDraft),
                  const SizedBox(width: AppSizes.space2),
                ],
                Expanded(
                  child: lastStep
                      ? FilledButton(
                          key: const Key('new-send'),
                          // Off while credits are short (the review says how many).
                          onPressed: vm.canGoOn ? onSend : null,
                          child: BusyLabel(busy: vm.send.running, label: 'Send'),
                        )
                      : FilledButton(
                          key: const Key('new-next'),
                          onPressed: vm.canGoOn ? vm.next : null,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Next: ${newAssessmentSteps[vm.step + 1].toLowerCase()}'),
                          ),
                        ),
                ),
              ],
            ),
            if (saveDraft != null && !onItsSide) ...[const SizedBox(height: AppSizes.space2), saveDraft],
          ],
        ),
      ),
    );
  }
}

/// The New assessment steps, by name, for the step bar and the Next button.
const newAssessmentSteps = ['Details', 'Students', 'Questions', 'Review'];
