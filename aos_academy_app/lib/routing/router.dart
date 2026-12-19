// AOS26: builds the screens opened by name (Navigator.pushNamed).
//
// The first screen is chosen by the login state (ui/startup/widgets/
// auth_gate.dart); everything opened on top of it is listed here, so each
// screen gets its view model from the repositories in one place.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/profile/profile_repository.dart';
import '../data/services/external_link_service.dart';
import '../ui/auth/forgot_password/view_models/forgot_password_viewmodel.dart';
import '../ui/auth/forgot_password/widgets/forgot_password_screen.dart';
import '../ui/change_password/view_models/change_password_viewmodel.dart';
import '../ui/change_password/widgets/change_password_screen.dart';
import '../ui/plan/widgets/plan_screen.dart';
import '../ui/profile/view_models/profile_viewmodel.dart';
import '../ui/profile/widgets/profile_screen.dart';
import 'routes.dart';

Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  return switch (settings.name) {
    Routes.profile => MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => ProfileScreen(
          viewModel: ProfileViewModel(
            authRepository: context.read<AuthRepository>(),
            profileRepository: context.read<ProfileRepository>(),
            links: context.read<ExternalLinkService>(),
          ),
        ),
      ),
    Routes.changePassword => MaterialPageRoute<bool>(
        settings: settings,
        builder: (context) => ChangePasswordScreen(
          viewModel: ChangePasswordViewModel(authRepository: context.read<AuthRepository>()),
        ),
      ),
    Routes.forgotPassword => MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => ForgotPasswordScreen(
          viewModel: ForgotPasswordViewModel(
            authRepository: context.read<AuthRepository>(),
            email: settings.arguments as String? ?? '',
          ),
        ),
      ),
    Routes.plan => MaterialPageRoute<void>(settings: settings, builder: (_) => const PlanScreen()),
    _ => null,
  };
}
