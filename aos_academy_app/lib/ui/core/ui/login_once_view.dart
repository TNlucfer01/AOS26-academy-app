// AOS26: a new student login, shown once (#9). The server keeps only a hash,
// so this is the only time the password can be read.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../themes/app_theme.dart';

class LoginOnceView extends StatelessWidget {
  const LoginOnceView({super.key, required this.studentName, required this.login});

  final String studentName;
  final StudentLogin login;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('login-once'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text("$studentName's login", style: AppText.heading),
        const SizedBox(height: AppSizes.space3),
        Container(
          padding: const EdgeInsets.all(AppSizes.space4),
          decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(AppSizes.radius)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Username', style: AppText.secondary),
              SelectableText(login.username, key: const Key('login-once-username'), style: AppText.title),
              const SizedBox(height: AppSizes.space3),
              const Text('Password', style: AppText.secondary),
              SelectableText(login.password, key: const Key('login-once-password'), style: AppText.title),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.space3),
        // The same words as Messages sent (#116).
        for (final line in login.sentTo)
          Text(
            line,
            style: line.contains('Not sent') ? AppText.secondary.copyWith(color: AppColors.textWarning) : AppText.secondary,
          ),
        const SizedBox(height: AppSizes.space2),
        const Text(
          "This password shows only now. If it's lost, send a new login from the student's page.",
          style: AppText.secondary,
        ),
      ],
    );
  }
}

/// Shows [login] in a dialog with Done.
Future<void> showLoginOnce(BuildContext context, {required String studentName, required StudentLogin login}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      content: SingleChildScrollView(child: LoginOnceView(studentName: studentName, login: login)),
      actions: [
        FilledButton(
          key: const Key('login-once-done'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}
