// AOS26: holds back a screen opened straight from a URL (a browser refresh
// or a bookmark) until the saved login has been checked.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/auth/auth_repository.dart';
import 'checking_screen.dart';

/// Shows [builder]'s screen once the academy is logged in, and the checking
/// screen before that, so the screen doesn't call the API without the token.
/// If the check ends any other way, main.dart closes this screen and the
/// first screen (login or Try again) shows.
class AfterLoginCheck extends StatelessWidget {
  const AfterLoginCheck({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.select<AuthRepository, bool>((auth) => auth.status == AuthStatus.loggedIn);
    return loggedIn ? builder(context) : const CheckingScreen();
  }
}
