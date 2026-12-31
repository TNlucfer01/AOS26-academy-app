// AOS26: Academy app entry point (production backend). For a backend on this
// PC, run lib/main_development.dart instead.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
import 'config/environment.dart';
import 'data/repositories/alerts/alerts_repository.dart';
import 'data/repositories/auth/auth_repository.dart';
import 'data/repositories/home/home_repository.dart';
import 'routing/router.dart';
import 'routing/routes.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/startup/widgets/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ...remoteServices(apiBaseUrl: Environment.productionApiUrl),
        ...repositories(),
      ],
      child: const AcademyApp(),
    ),
  );
}

/// The app's root: the theme, the first screen for the login state, and the
/// screens opened by name.

class AcademyApp extends StatefulWidget {
  const AcademyApp({super.key});

  @override
  State<AcademyApp> createState() => _AcademyAppState();
}

class _AcademyAppState extends State<AcademyApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final AuthRepository _auth = context.read<AuthRepository>();
  late final AlertsRepository _alerts = context.read<AlertsRepository>();
  late final HomeRepository _home = context.read<HomeRepository>();
  late final AppLifecycleListener _lifecycle;
  AuthStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
    _alerts.addListener(_openPressedAlert);
    // The phone may have had no internet when it had to turn alerts on or off.
    _lifecycle = AppLifecycleListener(onResume: () {
      _alerts.sync();
      _home.refreshIfLoggedIn();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _alerts.removeListener(_openPressedAlert);
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  /// On Log out or an ended login, close every screen opened on top, so the
  /// login screen shows.
  void _onAuthChanged() {
    final status = _auth.status;
    if (status != _lastStatus && status != AuthStatus.loggedIn) {
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
    _lastStatus = status;
    _openPressedAlert();
  }

  /// Opens the page of a pressed Phone alert, once an academy is logged in.
  void _openPressedAlert() {
    final navigator = _navigator.currentState;
    if (navigator == null || _auth.status != AuthStatus.loggedIn) return;
    final page = Routes.forAlert(_alerts.takePressed() ?? const {});
    if (page != null) navigator.pushNamed(page);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Abacus Online Academy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      home: const AuthGate(),
      onGenerateRoute: onGenerateRoute,
    );
  }
}
