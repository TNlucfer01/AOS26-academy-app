// AOS26: A-04 Profile, first piece: who is logged in and Log out. Academy
// details, change password, plan and help come with ticket #5.

import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.auth});

  final AuthController auth;

  Future<void> _logOut(BuildContext context) async {
    Navigator.of(context).popUntil((route) => route.isFirst);
    await auth.logOut();
  }

  @override
  Widget build(BuildContext context) {
    final academy = auth.academy;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.space4),
        children: [
          if (academy != null) ...[
            Text(academy.name, style: AppText.heading),
            const SizedBox(height: AppSizes.space1),
            Text(academy.email, style: AppText.secondary),
            const SizedBox(height: AppSizes.space6),
          ],
          OutlinedButton.icon(
            key: const Key('profile-logout'),
            onPressed: () => _logOut(context),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
