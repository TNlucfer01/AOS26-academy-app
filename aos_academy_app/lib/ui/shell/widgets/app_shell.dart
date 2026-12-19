// AOS26: the app shell after login (AD-2): 5 bottom tabs, Home, Students,
// Assessments, Competitions, Promote, and a profile icon on Home. Each later
// ticket fills one tab.

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../core/ui/expired_banner.dart';
import '../../core/ui/tab_placeholder.dart';
import '../../home/view_models/home_viewmodel.dart';
import '../../home/widgets/home_screen.dart';
import '../view_models/shell_viewmodel.dart';
import 'app_tab.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.viewModel, required this.homeViewModel});

  final ShellViewModel viewModel;
  final HomeViewModel homeViewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(viewModel.onHome ? viewModel.academyName : appTabs[viewModel.tabIndex].label),
          actions: [
            if (viewModel.onHome)
              IconButton(
                key: const Key('profile-icon'),
                tooltip: 'Profile',
                icon: const Icon(Icons.account_circle_outlined),
                onPressed: () => Navigator.of(context).pushNamed(Routes.profile),
              ),
          ],
        ),
        body: Column(
          children: [
            if (viewModel.expiredMessage != null)
              ExpiredBanner(
                message: viewModel.expiredMessage!,
                onRenew: () => Navigator.of(context).pushNamed(Routes.plan),
              ),
            Expanded(
              child: IndexedStack(
                index: viewModel.tabIndex,
                children: [
                  HomeScreen(viewModel: homeViewModel, onOpenTab: viewModel.selectTab),
                  for (final tab in appTabs.skip(1)) TabPlaceholder(label: tab.label),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: viewModel.tabIndex,
          onDestinationSelected: viewModel.selectTab,
          destinations: [
            for (final tab in appTabs)
              NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selectedIcon), label: tab.label),
          ],
        ),
      ),
    );
  }
}
