// AOS26: Change password (ticket #5). Closes with `true` when saved, so
// Profile can say that the other phones are logged out.

import 'package:material_ui/material_ui.dart';

import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../view_models/change_password_viewmodel.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.viewModel});

  final ChangePasswordViewModel viewModel;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.viewModel.save.addListener(_closeWhenSaved);
  }

  @override
  void dispose() {
    widget.viewModel.save.removeListener(_closeWhenSaved);
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  void _closeWhenSaved() {
    if (widget.viewModel.save.completed && mounted) Navigator.of(context).pop(true);
  }

  void _save() => widget.viewModel.submit((current: _current.text, next: _next.text, repeat: _repeat.text));

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.space6),
          child: ListenableBuilder(
            listenable: Listenable.merge([viewModel, viewModel.save]),
            builder: (context, _) {
              final error = viewModel.error;
              return AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('change-current'),
                      controller: _current,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: 'Current password',
                        errorText: viewModel.fieldError('currentPassword'),
                      ),
                    ),
                    const SizedBox(height: AppSizes.space4),
                    TextField(
                      key: const Key('change-new'),
                      controller: _next,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      decoration: InputDecoration(
                        labelText: 'New password',
                        helperText: 'At least 10 characters.',
                        errorText: viewModel.fieldError('newPassword'),
                      ),
                    ),
                    const SizedBox(height: AppSizes.space4),
                    TextField(
                      key: const Key('change-repeat'),
                      controller: _repeat,
                      obscureText: true,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) => _save(),
                      decoration: InputDecoration(
                        labelText: 'Type it again',
                        errorText: viewModel.fieldError('repeat'),
                      ),
                    ),
                    if (error != null && error.field == null) ...[
                      const SizedBox(height: AppSizes.space4),
                      Text(error.message, key: const Key('change-error'), style: AppText.error),
                    ],
                    const SizedBox(height: AppSizes.space6),
                    const Text('Your other phones will be logged out. This one stays logged in.', style: AppText.secondary),
                    const SizedBox(height: AppSizes.space4),
                    FilledButton(
                      key: const Key('change-save'),
                      onPressed: viewModel.save.running ? null : _save,
                      child: BusyLabel(busy: viewModel.save.running, label: 'Save new password'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
