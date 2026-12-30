// AOS26: New group and Edit group (AD-38): a name, and the students in it.

import 'package:material_ui/material_ui.dart';

import '../../../utils/text.dart';
import '../../core/command_api_error.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/level_chip_bar.dart';
import '../../core/ui/search_box.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/step_flow.dart';
import '../view_models/group_form_viewmodel.dart';

class GroupFormScreen extends StatelessWidget {
  const GroupFormScreen({super.key, required this.viewModel});

  final GroupFormViewModel viewModel;

  Future<void> _save(BuildContext context) async {
    if (viewModel.moving.isNotEmpty && !await _confirmMove(context)) return;
    await viewModel.save.execute();
    if (!context.mounted) return;
    if (viewModel.save.completed) {
      showMessage(context, '${viewModel.name.trim()} is saved.');
      Navigator.of(context).pop();
    } else if (viewModel.nameError == null) {
      showMessage(context, viewModel.save.errorMessage);
    }
  }

  /// A student is in one group, so the academy hears who leaves another one.
  Future<bool> _confirmMove(BuildContext context) async {
    final moving = viewModel.moving;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('group-move-dialog'),
        title: Text('Move ${plural(moving.length, 'student')}?'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('A student can be in one group.'),
              const SizedBox(height: AppSizes.space2),
              for (final s in moving) Text('${s.name} leaves ${viewModel.otherGroupOf(s)}.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(
            key: const Key('group-move-yes'),
            // The theme makes buttons full width; in a dialog's row it must size to its text.
            style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Move'),
          ),
        ],
      ),
    );
    return (sure ?? false) && context.mounted;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.load, viewModel.save]),
      builder: (context, _) => StepFlowBackGuard(
        unsaved: () => viewModel.hasUnsavedChanges,
        child: Scaffold(
          appBar: AppBar(
            leading: StepFlowCloseButton(unsaved: () => viewModel.hasUnsavedChanges),
            title: Text(viewModel.groupId == null ? 'New group' : 'Edit group'),
          ),
          body: viewModel.load.loaded
              ? _Form(viewModel: viewModel, onSave: () => _save(context))
              : AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('group-form-retry'),
                  onRetry: viewModel.load.execute,
                ),
        ),
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.viewModel, required this.onSave});

  final GroupFormViewModel viewModel;
  final VoidCallback onSave;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _name = TextEditingController(text: widget.viewModel.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final students = vm.students;
    final query = vm.searchQuery.trim();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space4, AppSizes.space4, 0),
          child: TextField(
            key: const Key('group-name'),
            controller: _name,
            maxLength: GroupFormViewModel.maxNameLength,
            onChanged: (v) => vm.name = v,
            decoration: InputDecoration(labelText: 'Name', hintText: 'Saturday 4 pm', errorText: vm.nameError),
          ),
        ),
        SearchBox(
          fieldKey: const Key('group-search'),
          clearKey: const Key('group-search-clear'),
          hintText: 'Search name or roll number',
          value: vm.searchQuery,
          onChanged: vm.search,
        ),
        LevelChipBar(
          choices: vm.levelChoices,
          selected: vm.levelFilter,
          keyPrefix: 'group-level',
          onSelected: vm.chooseLevel,
        ),
        const Divider(),
        Expanded(
          child: students.isEmpty
              ? (query.isNotEmpty
                  ? NoSearchMatches(query: query, onClear: () => vm.search(''))
                  : const Center(child: Text('No students yet.', style: AppText.secondary)))
              : ListView.builder(
                  itemCount: students.length,
                  itemBuilder: (context, i) {
                    final s = students[i];
                    final other = vm.otherGroupOf(s);
                    return CheckboxListTile(
                      key: Key('group-pick-${s.id}'),
                      value: vm.isPicked(s.id),
                      onChanged: (_) => vm.toggle(s.id),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(s.name, style: AppText.label),
                      subtitle: Text(
                        other == null ? s.levelName : '${s.levelName} · in $other',
                        style: AppText.secondary,
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.space4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(plural(vm.picked.length, 'student'), key: const Key('group-picked'), style: AppText.label),
                const SizedBox(height: AppSizes.space2),
                FilledButton(
                  key: const Key('group-save'),
                  onPressed: vm.canSave ? widget.onSave : null,
                  child: BusyLabel(busy: vm.save.running, label: 'Save group'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
