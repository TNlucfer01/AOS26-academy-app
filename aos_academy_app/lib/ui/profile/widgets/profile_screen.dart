// AOS26: A-04 Profile (ticket #5).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/academy_profile.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/app_card.dart';
import '../../core/ui/async_load_view.dart';
import '../../core/ui/snackbar.dart';
import '../view_models/profile_viewmodel.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.viewModel});

  final ProfileViewModel viewModel;

  Future<void> _changePassword(BuildContext context) async {
    final changed = await Navigator.of(context).pushNamed<bool>(Routes.changePassword);
    if (changed == true && context.mounted) {
      showMessage(context, 'Password changed. Your other phones are logged out.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load]),
        builder: (context, _) {
          final profile = viewModel.profile;
          return ListView(
            padding: const EdgeInsets.all(AppSizes.space4),
            children: [
              if (profile != null)
                _Details(profile: profile)
              else if (viewModel.load.running || viewModel.loadError != null)
                AsyncLoadView(
                  running: viewModel.load.running,
                  error: viewModel.loadError,
                  retryKey: const Key('profile-retry'),
                  onRetry: viewModel.load.execute,
                ),
              const SizedBox(height: AppSizes.space6),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      key: const Key('profile-plan'),
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: const Text('Plan and payments'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).pushNamed(Routes.plan),
                    ),
                    const Divider(),
                    ListTile(
                      key: const Key('profile-messages'),
                      leading: const Icon(Icons.forum_outlined),
                      title: const Text('Messages sent'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).pushNamed(Routes.familyMessages),
                    ),
                    const Divider(),
                    ListTile(
                      key: const Key('profile-change-password'),
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Change password'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _changePassword(context),
                    ),
                    const Divider(),
                    ListenableBuilder(
                      listenable: viewModel.openHelp,
                      builder: (context, _) => ListTile(
                        key: const Key('profile-help'),
                        leading: const Icon(Icons.chat_outlined),
                        title: const Text('Help'),
                        subtitle: Text(viewModel.helpError ?? 'WhatsApp Markitech'),
                        onTap: viewModel.openHelp.execute,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.space6),
              OutlinedButton.icon(
                key: const Key('profile-logout'),
                onPressed: viewModel.logout.execute,
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.profile});

  final AcademyProfile profile;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String?)>[
      ('Owner', profile.ownerName),
      ('Phone', profile.phone),
      ('WhatsApp', profile.whatsapp),
      ('Email', profile.email),
      ('Address', profile.address),
      ('Login email', profile.loginEmail),
    ];
    return Column(
      key: const Key('profile-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(profile.name, style: AppText.heading),
        const SizedBox(height: AppSizes.space4),
        for (final (label, value) in rows)
          if (value != null && value.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSizes.space3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 110, child: Text(label, style: AppText.secondary)),
                  Expanded(child: Text(value, style: AppText.body)),
                ],
              ),
            ),
        const SizedBox(height: AppSizes.space1),
        const Text('To change these details, contact Markitech.', style: AppText.secondary),
      ],
    );
  }
}
