// AOS26: the app shell after login (AD-2): 5 bottom tabs, Home, Students,
// Assessments, Competitions, Promote, and a profile icon on Home. Each later
// ticket fills one tab.

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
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
          title: viewModel.onHome
              ? _HomeTitle(name: viewModel.academyName, logo: viewModel.logo)
              : viewModel.tabIndex == studentsTabIndex
              ? _StudentsTitle(viewModel: studentsViewModel)
              : Text(appTabs[viewModel.tabIndex].label),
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
          // Under 360 px five labels wrap into each other; the filled icon, pill and
          // app bar title still name the tab, and a long press shows its label.
          labelBehavior: MediaQuery.sizeOf(context).width < 360
              ? NavigationDestinationLabelBehavior.alwaysHide
              : NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            for (final tab in appTabs)
              NavigationDestination(icon: Icon(tab.icon), selectedIcon: Icon(tab.selectedIcon), label: tab.label),
          ],
        ),
      ),
    );
  }
}

/// Home's header: the academy's logo, when it has one, beside its name (A-01).
class _HomeTitle extends StatelessWidget {
  const _HomeTitle({required this.name, required this.logo});

  final String name;
  final Uint8List? logo;

  static const _logoSize = AppSizes.space8;

  @override
  Widget build(BuildContext context) {
    final logo = this.logo;
    if (logo == null) return Text(name);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.memory(
          logo,
          key: const Key('home-logo'),
          width: _logoSize,
          height: _logoSize,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          semanticLabel: '$name logo',
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (frame == null && !wasSynchronouslyLoaded) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(right: AppSizes.space3),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppSizes.radius),
                child: child,
              ),
            );
          },
          errorBuilder: (context, error, stack) => const SizedBox.shrink(),
        ),
        Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}

/// Students' title with the academy's count, "Students (82)" (A-07). It
/// listens to the Students list on its own, so typing a search doesn't
/// rebuild the whole shell.
class _StudentsTitle extends StatelessWidget {
  const _StudentsTitle({required this.viewModel});

  final StudentsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel.load,
      builder: (context, _) {
        final label = appTabs[studentsTabIndex].label;
        final count = viewModel.allCount;
        return Text(count == null ? label : '$label ($count)', key: const Key('students-title'));
      },
    );
  }
}
