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
              const SizedBox(height: AppSizes.space3),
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
              const SizedBox(height: AppSizes.space3),
              // Log out sits in a card of its own, in red, as in the redesign (#134).
              AppCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  key: const Key('profile-logout'),
                  leading: const Icon(Icons.logout, color: AppColors.textDanger),
                  title: Text('Log out', style: AppText.label.copyWith(color: AppColors.textDanger)),
                  onTap: viewModel.logout.execute,
                ),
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
      ('WhatsApp', profile.whatsapp),
      ('Address', profile.address),
      ('Login email', profile.loginEmail),
    ];
    final words = profile.name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.take(2).map((w) => w[0].toUpperCase()).join();
    final contact = [profile.email, profile.phone].whereType<String>().where((v) => v.isNotEmpty).join(' · ');
    // As in the redesign (#134): the academy's initials, name and contact,
    // with the other details the server keeps under them.
    return AppCard(
      key: const Key('profile-details'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: AppColors.bgBrandMuted, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      fontFamily: AppText.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Palette.blue700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.name, style: AppText.heading.copyWith(fontWeight: FontWeight.w700)),
                    if (contact.isNotEmpty) Text(contact, style: AppText.secondary),
                    const SizedBox(height: 2),
                    Text(
                      'To change these, contact Markitech.',
                      style: AppText.secondary.copyWith(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space3),
          for (final (label, value) in rows)
            if (value != null && value.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSizes.space2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 110, child: Text(label, style: AppText.secondary)),
                    Expanded(child: Text(value, style: AppText.body)),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
