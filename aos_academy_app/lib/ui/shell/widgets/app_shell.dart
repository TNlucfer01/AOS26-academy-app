// AOS26: the app shell after login (AD-2): 5 bottom tabs, Home, Students,
// Assessments, Competitions, Messages, and a profile icon on each. Each later
// ticket fills one tab.

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/header_button.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/expired_banner.dart';
import '../../assessments/view_models/assessments_viewmodel.dart';
import '../../assessments/widgets/assessments_screen.dart';
import '../../competitions/view_models/competitions_viewmodel.dart';
import '../../competitions/widgets/competitions_screen.dart';
import '../../home/view_models/home_viewmodel.dart';
import '../../home/widgets/home_activity_view.dart' show HomeTargets;
import '../../home/widgets/home_screen.dart';
import '../../family_messages/view_models/family_messages_viewmodel.dart';
import '../../family_messages/widgets/family_messages_screen.dart';
import '../../students/view_models/students_viewmodel.dart';
import '../../students/widgets/students_screen.dart';
import '../view_models/shell_viewmodel.dart';
import 'app_tab.dart';
import 'nav_label_fit.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.viewModel,
    required this.homeViewModel,
    required this.studentsViewModel,
    required this.assessmentsViewModel,
    required this.competitionsViewModel,
    required this.messagesViewModel,
  });

  final ShellViewModel viewModel;
  final HomeViewModel homeViewModel;
  final StudentsViewModel studentsViewModel;
  final AssessmentsViewModel assessmentsViewModel;
  final CompetitionsViewModel competitionsViewModel;
  final FamilyMessagesViewModel messagesViewModel;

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
              : HeaderTitle(appTabs[viewModel.tabIndex].label),
          actions: [
            // Promote by marks and tests (#142), and Select for multi-select mode.
            if (viewModel.tabIndex == studentsTabIndex)
              ListenableBuilder(
                listenable: studentsViewModel,
                builder: (context, _) => studentsViewModel.selecting
                    ? const SizedBox.shrink()
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HeaderButton(
                            key: const Key('shell-promote'),
                            onPressed: () => Navigator.of(context).pushNamed(Routes.promote),
                            child: const Text('Promote'),
                          ),
                          HeaderButton(
                            key: const Key('shell-select'),
                            onPressed: studentsViewModel.startSelecting,
                            child: const Text('Select'),
                          ),
                        ],
                      ),
              ),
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
            if (viewModel.planEnded)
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
                  StudentsScreen(viewModel: studentsViewModel, planEnded: viewModel.planEnded),
                  AssessmentsScreen(viewModel: assessmentsViewModel, planEnded: viewModel.planEnded),
                  CompetitionsScreen(viewModel: competitionsViewModel),
                  FamilyMessagesScreen(viewModel: messagesViewModel, embedded: true, canAnnounce: !viewModel.planEnded),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: _BottomTabs(viewModel: viewModel),
      ),
    );
  }
}

/// The five tabs (AD-2). Labels always show, keep to one line and shrink
/// together to fit (nav_label_fit.dart). No tab has a tooltip: its label says
/// it. That also keeps the bar free of tooltip overlays while the window is
/// resized (the RawTooltip layout assertion at 280 px).
class _BottomTabs extends StatelessWidget {
  const _BottomTabs({required this.viewModel});

  final ShellViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final style =
        Theme.of(context).navigationBarTheme.labelTextStyle?.resolve({WidgetState.selected}) ?? AppText.label;
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = navLabelScale(
          width: constraints.maxWidth,
          labels: [for (final tab in appTabs) tab.label],
          style: style,
          textScaler: media.textScaler,
          textDirection: Directionality.of(context),
        );
        final ownSize = media.textScaler.scale(style.fontSize ?? 12) / (style.fontSize ?? 12);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(ownSize * scale)),
          child: NavigationBar(
            key: const Key('bottom-tabs'),
            selectedIndex: viewModel.tabIndex,
            onDestinationSelected: viewModel.selectTab,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: [
              for (final tab in appTabs)
                NavigationDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  label: tab.label,
                  tooltip: '',
                ),
            ],
          ),
        );
      },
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
    if (logo == null) return HeaderTitle(name);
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
        Flexible(child: HeaderTitle(name)),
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
        // Beside Promote, Select and the profile icon a small phone has little
        // room: the count shrinks rather than being cut.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(count == null ? label : '$label ($count)', key: const Key('students-title')),
        );
      },
    );
  }
}
