// AOS26: A-01 Login (AD-1, AD-4).
//
// Email + password. The server decides every answer; this screen only shows
// it: wrong login, a 15-minute pause after 5 wrong passwords (with the time
// left), a login paused by Markitech (the owner's reason and a WhatsApp
// Markitech link), and not paid yet. "Forgot password" comes with ticket #4.

import 'package:material_ui/material_ui.dart';

import '../api/academy_api.dart';
import '../auth/auth_controller.dart';
import '../theme/app_theme.dart';

/// Opens a link outside the app (WhatsApp). Passed in so tests can catch it.
typedef UrlOpener = Future<bool> Function(Uri url);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth, required this.openUrl});

  final AuthController auth;
  final UrlOpener openUrl;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  ApiException? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _logIn() async {
    if (_busy) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = ApiException(
            status: 400,
            code: 'REQUIRED',
            message: email.isEmpty ? 'Enter your email.' : 'Enter your password.',
            field: email.isEmpty ? 'email' : 'password',
          ));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.logIn(email: email, password: password);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _fieldError(String field) => _error?.field == field ? _error!.message : null;

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.space6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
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
                      decoration: InputDecoration(labelText: 'Email', errorText: _fieldError('email')),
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
                        errorText: _fieldError('password'),
                        suffixIcon: IconButton(
                          tooltip: _showPassword ? 'Hide password' : 'Show password',
                          icon: Icon(_showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSizes.space6),
                    if (error != null && error.field == null) ...[
                      _LoginProblem(error: error, openUrl: widget.openUrl),
                      const SizedBox(height: AppSizes.space4),
                    ],
                    FilledButton(
                      key: const Key('login-submit'),
                      onPressed: _busy ? null : _logIn,
                      child: _busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnBrand),
                            )
                          : const Text('Log in'),
                    ),
                  ],
                ),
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
  const _LoginProblem({required this.error, required this.openUrl});

  final ApiException error;
  final UrlOpener openUrl;

  @override
  Widget build(BuildContext context) {
    if (error.code == LoginCodes.paused) return _PausedPanel(error: error, openUrl: openUrl);
    return Text(_message(), key: const Key('login-error'), style: AppText.error);
  }

  String _message() {
    if (error.code == LoginCodes.locked) {
      final seconds = (error.details['retryAfterSeconds'] as num?)?.toInt() ?? 15 * 60;
      final minutes = (seconds / 60).ceil();
      return 'Too many tries. Try again in $minutes ${minutes == 1 ? 'minute' : 'minutes'}.';
    }
    return error.message;
  }
}

class _PausedPanel extends StatelessWidget {
  const _PausedPanel({required this.error, required this.openUrl});

  final ApiException error;
  final UrlOpener openUrl;

  /// wa.me wants the number as digits only, with the country code.
  static Uri? whatsappLink(String? number) {
    if (number == null) return null;
    var digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) digits = '91$digits'; // an Indian mobile without +91
    return digits.isEmpty ? null : Uri.parse('https://wa.me/$digits');
  }

  @override
  Widget build(BuildContext context) {
    final reason = error.details['reason'] as String?;
    final link = whatsappLink(error.details['markitechWhatsapp'] as String?);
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
          if (link != null) ...[
            const SizedBox(height: AppSizes.space3),
            OutlinedButton.icon(
              key: const Key('login-whatsapp'),
              onPressed: () => openUrl(link),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('WhatsApp Markitech'),
            ),
          ],
        ],
      ),
    );
  }
}
