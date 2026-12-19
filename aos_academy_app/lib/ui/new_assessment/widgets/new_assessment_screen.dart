// AOS26: A-11 New assessment (ticket #16), steps 1 to 3 and Save as draft,
// and step 4, review and Send (#17).

import 'package:material_ui/material_ui.dart';

import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/assessment.dart';
import '../../../routing/routes.dart';
import '../../../utils/dates.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/error_message.dart';
import '../../core/ui/refusal_panel.dart';
import '../view_models/new_assessment_viewmodel.dart';

class NewAssessmentScreen extends StatelessWidget {
  const NewAssessmentScreen({super.key, required this.viewModel});

  final NewAssessmentViewModel viewModel;

  Future<void> _saveDraft(BuildContext context) async {
    await viewModel.saveDraft.execute();
    if (!context.mounted) return;
    if (viewModel.saveDraft.result case Ok(:final value)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${value.name} is saved as a draft.')));
      Navigator.of(context).pop();
    }
  }

  Future<void> _send(BuildContext context) async {
    await viewModel.send.execute();
    if (!context.mounted) return;
    if (viewModel.send.result case Ok(:final value)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${value.assessment.name} is sent. Parents get a message with the link.')),
      );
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
        return Scaffold(
          appBar: AppBar(
            leading: step > 0
                ? IconButton(
                    key: const Key('new-back'),
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back),
                    onPressed: viewModel.back,
                  )
                : null,
            title: Text(
              'New assessment  step ${step + 1}/${NewAssessmentViewModel.stepCount}',
              key: const Key('new-step'),
            ),
          ),
          body: form == null
              ? (viewModel.load.running
                  ? const Center(child: CircularProgressIndicator())
                  : Padding(
                      padding: const EdgeInsets.all(AppSizes.space6),
                      child: Center(
                        child: ErrorMessage(
                          message: viewModel.loadError ?? 'Something went wrong. Please try again.',
                          retryKey: const Key('new-retry'),
                          onRetry: viewModel.load.execute,
                        ),
                      ),
                    ))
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
    final shown = toIst(vm.endsAt);
    final day = await showDatePicker(
      context: context,
      initialDate: DateTime(shown.year, shown.month, shown.day),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (day == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: shown.hour, minute: shown.minute),
    );
    if (time == null) return;
    vm.endsAt = fromIst(day, time.hour, time.minute);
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
          maxLength: 80,
          onChanged: (v) => vm.name = v,
          decoration: InputDecoration(labelText: 'Name', hintText: 'Weekly 14', errorText: vm.fieldError('name')),
        ),
        const SizedBox(height: AppSizes.space3),
        TextField(
          key: const Key('new-minutes'),
          controller: _minutes,
          keyboardType: TextInputType.number,
          onChanged: (v) {
            final n = int.tryParse(v.trim());
            if (n != null) vm.timeLimitMinutes = n;
          },
          decoration: InputDecoration(
            labelText: 'Time limit for everyone (minutes)',
            errorText: vm.fieldError('timeLimitMinutes'),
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
        const Text('It closes by itself at the end time.', style: AppText.secondary),
      ],
    );
  }
}

class _Students extends StatelessWidget {
  const _Students({required this.viewModel});

  final NewAssessmentViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final vm = viewModel;
    final students = vm.students;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${vm.picked.length} picked · ${vm.creditsLeft} credits left',
                  key: const Key('new-picked'),
                  style: AppText.label,
                ),
              ),
              TextButton(
                key: const Key('new-pick-all'),
                onPressed: students.isEmpty ? null : vm.toggleAllShown,
                child: const Text('Pick all shown'),
              ),
            ],
          ),
        ),
        if (vm.fieldError('studentIds') != null)
          Text(
            vm.fieldError('studentIds')!,
            style: AppText.secondary.copyWith(color: AppColors.textDanger),
          ),
        SizedBox(
          height: AppSizes.buttonHeight,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space1),
            children: [
              for (final level in vm.levelChoices) ...[
                FilterChip(
                  key: Key('new-level-${level.value}'),
                  label: Text(level.words),
                  selected: vm.levelFilter == level.value,
                  onSelected: (_) => vm.chooseLevel(level.value),
                ),
                const SizedBox(width: AppSizes.space2),
              ],
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: students.isEmpty
              ? const Center(child: Text('No active students at this level.', style: AppText.secondary))
              : ListView.builder(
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
            '${l.levelName} · ${l.students == 1 ? '1 student' : '${l.students} students'}',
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
        Text('${vm.name.trim()} · ${vm.timeLimitMinutes} min', key: const Key('review-title'), style: AppText.heading),
        const SizedBox(height: AppSizes.space1),
        Text('Ends ${formatDayTime(vm.endsAt)}', style: AppText.secondary),
        Text(
          '${vm.creditsNeeded == 1 ? '1 student' : '${vm.creditsNeeded} students'} · '
          '${levels.map((l) => l.levelName).join(', ')}',
          key: const Key('review-students'),
          style: AppText.secondary,
        ),
        const SizedBox(height: AppSizes.space3),
        for (final l in levels)
          Text(
            '${l.levelName}: ${vm.countsFor(l.level).total} questions',
            key: Key('review-level-${l.level}'),
            style: AppText.body,
          ),
        const SizedBox(height: AppSizes.space4),
        if (missing > 0)
          Container(
            key: const Key('review-short'),
            padding: const EdgeInsets.all(AppSizes.space4),
            decoration: BoxDecoration(
              color: AppColors.bgWarningSubtle,
              borderRadius: BorderRadius.circular(AppSizes.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'You need ${vm.creditsNeeded} credits and have ${vm.creditsLeft}. '
                  '${missing == 1 ? '1 credit is' : '$missing credits are'} missing.',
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
                      onPressed: () => Navigator.of(context).pushNamed(Routes.plan),
                      child: const Text('Buy add-on'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          Text(
            'Sending holds ${vm.creditsNeeded} of your ${vm.creditsLeft} credits, and each parent gets a message '
            'with the test name, end time and a link to the Student app.',
            key: const Key('review-credits'),
            style: AppText.secondary,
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
    // Short of credits is shown in the review itself; other refusals here.
    final sendError = vm.sendError?.code == ApiErrorCodes.creditsShort ? null : vm.sendError;
    final error = vm.saveError ?? sendError;
    final lastStep = vm.step == NewAssessmentViewModel.stepCount - 1;
    final busy = vm.saveDraft.running || vm.send.running;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A refusal with no field, like an ended plan: its words and Renew.
            if (error != null && error.field == null) ...[
              RefusalPanel(error: error),
              const SizedBox(height: AppSizes.space2),
            ],
            if (lastStep)
              FilledButton(
                key: const Key('new-send'),
                // Off while credits are short (the review says how many).
                onPressed: vm.canGoOn && !busy ? onSend : null,
                child: BusyLabel(busy: vm.send.running, label: 'Send'),
              )
            else
              FilledButton(
                key: const Key('new-next'),
                onPressed: vm.canGoOn ? vm.next : null,
                child: Text(vm.step == 2 ? 'Next: review' : 'Next'),
              ),
            if (vm.step >= 2) ...[
              const SizedBox(height: AppSizes.space2),
              OutlinedButton(
                key: const Key('new-save-draft'),
                onPressed: (vm.step == 3 || vm.canGoOn) && !busy ? onSaveDraft : null,
                child: BusyLabel(busy: vm.saveDraft.running, label: 'Save as draft'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
