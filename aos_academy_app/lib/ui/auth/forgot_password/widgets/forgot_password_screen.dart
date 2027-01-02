// AOS26: A-02 Forgot password (ticket #4).

import 'package:material_ui/material_ui.dart';

import '../../../core/themes/app_theme.dart';
import '../../../core/ui/busy_label.dart';
import '../../../core/ui/header_title.dart';
import '../view_models/forgot_password_viewmodel.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.viewModel});

  final ForgotPasswordViewModel viewModel;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.viewModel.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() => widget.viewModel.send.execute(_email.text);

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Scaffold(
      appBar: AppBar(title: const HeaderTitle('Forgot password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.space6),
          child: ListenableBuilder(
            listenable: viewModel.send,
            builder: (context, _) {
              if (viewModel.send.completed) return const _LinkSent();
              final error = viewModel.error;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Enter the email you log in with. We'll send you a link to set a new password.",
                    style: AppText.body,
                  ),
                  const SizedBox(height: AppSizes.space6),
                  TextField(
                    key: const Key('forgot-email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      labelText: 'Email',
                      errorText: error?.field == 'email' ? error!.message : null,
                    ),
                  ),
                  if (error != null && error.field == null) ...[
                    const SizedBox(height: AppSizes.space4),
                    Text(error.message, key: const Key('forgot-error'), style: AppText.error),
                  ],
                  const SizedBox(height: AppSizes.space6),
                  FilledButton(
                    key: const Key('forgot-send'),
                    onPressed: viewModel.send.running ? null : _send,
                    child: BusyLabel(busy: viewModel.send.running, label: 'Send link'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LinkSent extends StatelessWidget {
  const _LinkSent();

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('forgot-sent'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Check your email', style: AppText.heading),
        const SizedBox(height: AppSizes.space2),
        const Text(
          'If an academy logs in with this email, we have sent it a link to set a new password. '
          'The link works once, for 15 minutes. After that, log in here with the new password.',
          style: AppText.body,
        ),
        const SizedBox(height: AppSizes.space6),
        OutlinedButton(
          key: const Key('forgot-back'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back to log in'),
        ),
      ],
    );
  }
}
