// AOS26: A-01 Login (AD-1, AD-4).
//
// Email + password. The screen shows what the server answered: wrong login,
// a 15-minute pause after 5 wrong passwords (with the time left), a login
// paused by Markitech (the owner's reason and a WhatsApp Markitech link), and
// not paid yet. Forgot password opens #4's screen with the email typed so far.

import 'package:material_ui/material_ui.dart';

import '../../../../data/services/api/api_exception.dart';
import '../../../../routing/routes.dart';
import '../../../core/themes/app_theme.dart';
import '../../../core/ui/busy_label.dart';
import '../view_models/login_viewmodel.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.viewModel});

  final LoginViewModel viewModel;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _logIn() => widget.viewModel.login.execute((email: _email.text, password: _password.text));

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.space6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: ListenableBuilder(
                listenable: viewModel.login,
                builder: (context, _) {
                  final error = viewModel.error;
                  String? fieldError(String field) => error?.field == field ? error!.message : null;
                  return AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Abacus Online', style: AppText.title, textAlign: TextAlign.center),
                        const SizedBox(height: AppSizes.space1),
                        const Text('Academy login', style: AppText.secondary, textAlign: TextAlign.center),
                        const SizedBox(height: AppSizes.space8),
                        TextField(
                          key: const Key('login-email'),
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(labelText: 'Email', errorText: fieldError('email')),
                        ),
                        const SizedBox(height: AppSizes.space4),
                        TextField(
                          key: const Key('login-password'),
                          controller: _password,
                          obscureText: !_showPassword,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _logIn(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            errorText: fieldError('password'),
                            suffixIcon: IconButton(
                              tooltip: _showPassword ? 'Hide password' : 'Show password',
                              icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                              onPressed: () => setState(() => _showPassword = !_showPassword),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSizes.space6),
                        if (error != null && error.field == null) ...[
                          _LoginProblem(viewModel: viewModel, error: error),
                          const SizedBox(height: AppSizes.space4),
                        ],
                        FilledButton(
                          key: const Key('login-submit'),
                          onPressed: viewModel.login.running ? null : _logIn,
                          child: BusyLabel(busy: viewModel.login.running, label: 'Log in'),
                        ),
                        const SizedBox(height: AppSizes.space2),
                        TextButton(
                          key: const Key('login-forgot'),
                          onPressed: () => Navigator.of(context).pushNamed(
                            Routes.forgotPassword,
                            arguments: _email.text.trim(),
                          ),
                          child: const Text('Forgot password?'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What went wrong, in the server's words, plus the WhatsApp link when paused.
class _LoginProblem extends StatelessWidget {
  const _LoginProblem({required this.viewModel, required this.error});

  final LoginViewModel viewModel;
  final ApiException error;

  @override
  Widget build(BuildContext context) {
    if (error.code != ApiErrorCodes.paused) {
      return Text(LoginViewModel.problemText(error), key: const Key('login-error'), style: AppText.error);
    }
    final reason = error.details['reason'] as String?;
    return Container(
      key: const Key('login-paused'),
      padding: const EdgeInsets.all(AppSizes.space4),
      decoration: BoxDecoration(
        color: AppColors.bgWarningSubtle,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(error.message, style: AppText.label.copyWith(color: AppColors.textWarningStrong)),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: AppSizes.space2),
            Text('Reason: $reason', style: AppText.body),
          ],
          if (viewModel.pausedWhatsappLink != null) ...[
            const SizedBox(height: AppSizes.space3),
            OutlinedButton.icon(
              key: const Key('login-whatsapp'),
              onPressed: viewModel.openWhatsapp,
              icon: const Icon(Icons.chat_outlined),
              label: const Text('WhatsApp Markitech'),
            ),
          ],
        ],
      ),
    );
  }
}
