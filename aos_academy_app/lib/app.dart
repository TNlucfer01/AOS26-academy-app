// AOS26: the Academy app's root: the theme, and which screen shows for the
// login state (checking, logged out, logged in, server away).

import 'package:material_ui/material_ui.dart';

import 'api/academy_api.dart';
import 'auth/auth_controller.dart';
import 'auth/token_store.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

class AcademyApp extends StatefulWidget {
  const AcademyApp({super.key, required this.api, required this.tokens, required this.openUrl});

  final AcademyApi api;
  final TokenStore tokens;
  final UrlOpener openUrl;

  @override
  State<AcademyApp> createState() => _AcademyAppState();
}

class _AcademyAppState extends State<AcademyApp> {
  late final AuthController _auth = AuthController(api: widget.api, tokens: widget.tokens);

  @override
  void initState() {
    super.initState();
    _auth.start();
  }

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Abacus Online Academy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      home: ListenableBuilder(
        listenable: _auth,
        builder: (context, _) => switch (_auth.status) {
          AuthStatus.checking => const _Checking(),
          AuthStatus.loggedOut => LoginScreen(auth: _auth, openUrl: widget.openUrl),
          AuthStatus.loggedIn => AppShell(auth: _auth),
          AuthStatus.offline => _Offline(auth: _auth),
        },
      ),
    );
  }
}

class _Checking extends StatelessWidget {
  const _Checking();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _Offline extends StatelessWidget {
  const _Offline({required this.auth});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.space6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Can't reach Abacus Online. Check your internet and try again.",
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSizes.space6),
              FilledButton(
                key: const Key('offline-retry'),
                onPressed: auth.start,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
