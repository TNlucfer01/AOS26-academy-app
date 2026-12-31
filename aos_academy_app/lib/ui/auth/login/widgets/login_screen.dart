// AOS26: A-01 Login (AD-1, AD-4).
//
// Email + password. The screen shows what the server answered: wrong login,
// a 15-minute pause after 5 wrong passwords (with the time left), a login
// paused by Markitech (the owner's reason and a WhatsApp Markitech link), and
// not paid yet. Forgot password opens #4's screen with the email typed so far.

import 'package:material_ui/material_ui.dart';

import '../../../../routing/routes.dart';
import '../../../../utils/whatsapp.dart';
import '../../../core/themes/app_theme.dart';
import '../../../core/ui/busy_label.dart';
import '../../../core/ui/snackbar.dart';
import '../../../core/ui/warning_box.dart';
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
                  final fieldError = viewModel.fieldError;
                  return AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // The AO mark, name and line as in the redesign (#134).
                        Center(
                          child: ExcludeSemantics(
                            child: Container(
                              width: 72,
                              height: 72,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.bgBrand,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'AO',
                                style: AppText.title.copyWith(color: AppColors.textOnBrand),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSizes.space4),
                        Text(
                          'Abacus Online',
                          style: AppText.display.copyWith(color: AppColors.textBrand),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSizes.space1),
                        Text(
                          'Log in to your academy',
                          style: AppText.body.copyWith(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSizes.space6),
                        // Labels sit above the boxes, as in the design.
                        const _FieldLabel('Email'),
                        Semantics(
                          label: 'Email',
                          child: TextField(
                            key: const Key('login-email'),
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(errorText: fieldError('email')),
                          ),
                        ),
                        const SizedBox(height: AppSizes.space4),
                        const _FieldLabel('Password'),
                        Semantics(
                          label: 'Password',
                          child: TextField(
                            key: const Key('login-password'),
                            controller: _password,
                            obscureText: !_showPassword,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _logIn(),
                            decoration: InputDecoration(
                              errorText: fieldError('password'),
                              suffixIcon: IconButton(
                                tooltip: _showPassword ? 'Hide password' : 'Show password',
                                icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                onPressed: () => setState(() => _showPassword = !_showPassword),
                              ),
                            ),
                          ),
                        ),
                        // Forgot password sits under the password, on the right.
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            key: const Key('login-forgot'),
                            onPressed: () => Navigator.of(context).pushNamed(
                              Routes.forgotPassword,
                              arguments: _email.text.trim(),
                            ),
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        const SizedBox(height: AppSizes.space2),
                        if (viewModel.hasGeneralError) ...[
                          _LoginProblem(viewModel: viewModel),
                          const SizedBox(height: AppSizes.space4),
                        ],
                        FilledButton(
                          key: const Key('login-submit'),
                          onPressed: viewModel.login.running ? null : _logIn,
                          child: BusyLabel(busy: viewModel.login.running, label: 'Log in'),
                        ),
                        if (viewModel.helpWhatsappLink != null) ...[
                          const SizedBox(height: AppSizes.space6),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            children: [
                              const Text('Trouble logging in?', style: AppText.secondary),
                              TextButton(
                                key: const Key('login-help-whatsapp'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 32),
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => _openWhatsApp(context, viewModel.openHelpWhatsapp),
                                child: const Text('WhatsApp Markitech'),
                              ),
                            ],
                          ),
                        ],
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

Future<void> _openWhatsApp(BuildContext context, Future<bool> Function() open) async {
  if (!await open() && context.mounted) showMessage(context, noWhatsAppMessage);
}

/// What went wrong, in the server's words, plus the WhatsApp link when paused.
class _LoginProblem extends StatelessWidget {
  const _LoginProblem({required this.viewModel});

  final LoginViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final problem = viewModel.problemText;
    if (problem == null) return const SizedBox.shrink();
    if (!viewModel.isPaused) {
      return Text(problem, key: const Key('login-error'), style: AppText.error);
    }
    final reason = viewModel.pausedReason;
    return WarningBox(
      key: const Key('login-paused'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(problem, style: AppText.label.copyWith(color: AppColors.textWarningStrong)),
          if (reason != null && reason.isNotEmpty) ...[
            const SizedBox(height: AppSizes.space2),
            Text('Reason: $reason', style: AppText.body),
          ],
          if (viewModel.pausedWhatsappLink != null) ...[
            const SizedBox(height: AppSizes.space3),
            OutlinedButton.icon(
              key: const Key('login-whatsapp'),
              onPressed: () => _openWhatsApp(context, viewModel.openWhatsapp),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('WhatsApp Markitech'),
            ),
          ],
        ],
      ),
    );
  }
}

/// A form field's name above its box (14/600), as in the design. The box
/// itself carries the name for screen readers, so these words aren't read twice.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child:
              Text(words, style: AppText.secondary.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ),
      );
}
