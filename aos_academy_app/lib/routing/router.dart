// AOS26: builds the screens opened by name (Navigator.pushNamed).
//
// The first screen is chosen by the login state (ui/startup/widgets/
// auth_gate.dart); everything opened on top of it is listed here, so each
// screen gets its view model from the repositories in one place.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/repositories/auth/auth_repository.dart';
import '../ui/profile/view_models/profile_viewmodel.dart';
import '../ui/profile/widgets/profile_screen.dart';
import 'routes.dart';

Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  return switch (settings.name) {
    Routes.profile => MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => ProfileScreen(
          viewModel: ProfileViewModel(authRepository: context.read<AuthRepository>()),
        ),
      ),
    _ => null,
  };
}
