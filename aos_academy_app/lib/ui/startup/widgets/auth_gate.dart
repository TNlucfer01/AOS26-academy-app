// AOS26: which first screen shows for the login state: checking, login,
// the 5 tabs, or Try again when the server can't be reached.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/repositories/competitions/competitions_repository.dart';
import '../../assessments/view_models/assessments_viewmodel.dart';
import '../../competitions/view_models/competitions_viewmodel.dart';
import '../../../data/repositories/auth/auth_repository.dart';
import '../../../data/repositories/home/home_repository.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../auth/login/view_models/login_viewmodel.dart';
import '../../auth/login/widgets/login_screen.dart';
import '../../core/ui/owned_viewmodel.dart';
import '../../home/view_models/home_viewmodel.dart';
import '../../family_messages/view_models/family_messages_viewmodel.dart';
import '../../shell/view_models/shell_viewmodel.dart';
import '../../students/view_models/students_viewmodel.dart';
import '../../shell/widgets/app_shell.dart';
import '../view_models/offline_viewmodel.dart';
import 'checking_screen.dart';
import 'offline_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuild only when the login state changes, so each screen keeps its
    // view model while it shows.
    final status = context.select<AuthRepository, AuthStatus>((auth) => auth.status);
    final auth = context.read<AuthRepository>();
    return switch (status) {
      AuthStatus.checking => const CheckingScreen(),
      AuthStatus.loggedOut => OwnedViewModel<LoginViewModel>(
          create: (c) => LoginViewModel(authRepository: c.read<AuthRepository>()),
          builder: (vm) => LoginScreen(viewModel: vm),
        ),
      AuthStatus.loggedIn => MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (context) => ShellViewModel(authRepository: auth, homeRepository: context.read<HomeRepository>()),
            ),
            ChangeNotifierProvider(
              create: (context) => HomeViewModel(
                homeRepository: context.read<HomeRepository>(),
                assessmentsRepository: context.read<AssessmentsRepository>(),
                studentsRepository: context.read<StudentsRepository>(),
              ),
            ),
            ChangeNotifierProvider(
              create: (context) => StudentsViewModel(studentsRepository: context.read<StudentsRepository>()),
            ),
            ChangeNotifierProvider(
              create: (context) => AssessmentsViewModel(assessmentsRepository: context.read<AssessmentsRepository>()),
            ),
            ChangeNotifierProvider(
              create: (context) => CompetitionsViewModel(competitionsRepository: context.read<CompetitionsRepository>()),
            ),
            ChangeNotifierProvider(
              create: (context) => FamilyMessagesViewModel(studentsRepository: context.read<StudentsRepository>()),
            ),
          ],
          builder: (context, _) => AppShell(
            viewModel: context.read<ShellViewModel>(),
            homeViewModel: context.read<HomeViewModel>(),
            studentsViewModel: context.read<StudentsViewModel>(),
            assessmentsViewModel: context.read<AssessmentsViewModel>(),
            competitionsViewModel: context.read<CompetitionsViewModel>(),
            messagesViewModel: context.read<FamilyMessagesViewModel>(),
          ),
        ),
      AuthStatus.offline => OwnedViewModel<OfflineViewModel>(
          create: (c) => OfflineViewModel(authRepository: c.read<AuthRepository>()),
          builder: (vm) => OfflineScreen(viewModel: vm),
        ),
    };
  }
}
