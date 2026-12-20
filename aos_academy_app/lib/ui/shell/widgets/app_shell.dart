// AOS26: the app shell after login (AD-2): 5 bottom tabs, Home, Students,
// Assessments, Competitions, Promote, and a profile icon on Home. Each later
// ticket fills one tab.

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../core/ui/expired_banner.dart';
import '../../assessments/view_models/assessments_viewmodel.dart';
import '../../assessments/widgets/assessments_screen.dart';
import '../../competitions/view_models/competitions_viewmodel.dart';
import '../../competitions/widgets/competitions_screen.dart';
import '../../home/view_models/home_viewmodel.dart';
import '../../home/widgets/home_activity_view.dart' show HomeTargets;
import '../../home/widgets/home_screen.dart';
import '../../promote/view_models/promote_viewmodel.dart';
import '../../promote/widgets/promote_screen.dart';
import '../../students/view_models/students_viewmodel.dart';
import '../../students/widgets/students_screen.dart';
import '../view_models/shell_viewmodel.dart';
import 'app_tab.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.viewModel,
    required this.homeViewModel,
    required this.studentsViewModel,
    required this.assessmentsViewModel,
    required this.competitionsViewModel,
    required this.promoteViewModel,
  });

  final ShellViewModel viewModel;
  final HomeViewModel homeViewModel;
  final StudentsViewModel studentsViewModel;
  final AssessmentsViewModel assessmentsViewModel;
  final CompetitionsViewModel competitionsViewModel;
  final PromoteViewModel promoteViewModel;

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
                onRenew: () => Navigator.of(context).pushNamed(Routes.renew),
              ),
            Expanded(
              child: IndexedStack(
                index: viewModel.tabIndex,
                children: [
                  HomeScreen(
                    viewModel: homeViewModel,
                    onOpenTab: viewModel.selectTab,
                    onOpenWaiting: () {
                      studentsViewModel.showWaitingApproval();
                      viewModel.selectTab(HomeTargets.students);
                    },
                  ),
                  StudentsScreen(viewModel: studentsViewModel),
                  AssessmentsScreen(viewModel: assessmentsViewModel),
                  CompetitionsScreen(viewModel: competitionsViewModel),
                  PromoteScreen(viewModel: promoteViewModel),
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
