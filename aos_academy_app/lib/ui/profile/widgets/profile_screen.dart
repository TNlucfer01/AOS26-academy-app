// AOS26: A-04 Profile.

import 'package:material_ui/material_ui.dart';

import '../../core/themes/app_theme.dart';
import '../view_models/profile_viewmodel.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.viewModel});

  final ProfileViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final academy = viewModel.academy;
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
            onPressed: viewModel.logout.execute,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
