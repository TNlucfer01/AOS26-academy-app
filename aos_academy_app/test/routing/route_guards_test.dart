// AOS26: verifies authenticated routes are guarded by default and public routes opt out.

import 'package:aos_academy_app/data/repositories/auth/auth_repository.dart';
import 'package:aos_academy_app/data/repositories/auth/auth_repository_remote.dart';
import 'package:aos_academy_app/routing/router.dart';
import 'package:aos_academy_app/routing/routes.dart';
import 'package:aos_academy_app/ui/startup/widgets/after_login_check.dart';
import 'package:aos_academy_app/utils/result.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../testing/fakes/services/fake_api_client.dart';
import '../../testing/fakes/services/fake_token_storage_service.dart';

void main() {
  testWidgets('onGenerateRoute guards authenticated routes and leaves forgotPassword public', (tester) async {
    final api = FakeApiClient();
    final auth = AuthRepositoryRemote(apiClient: api, tokenStorage: FakeTokenStorageService());
    addTearDown(auth.dispose);
    await auth.login(email: api.academies.first.email, password: api.academies.first.password);

    late BuildContext ctx;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthRepository>.value(
        value: auth,
        child: MaterialApp(home: Builder(builder: (c) {
          ctx = c;
          return const SizedBox();
        })),
      ),
    );

    for (final name in [Routes.profile, Routes.changePassword, Routes.plan, Routes.addStudent]) {
      final route = onGenerateRoute(RouteSettings(name: name)) as MaterialPageRoute<dynamic>;
      expect(route.builder(ctx), isA<AfterLoginCheck>(), reason: '$name must be guarded');
    }

    final page = await api.getStudent(11) as Ok;
    final editRoute = onGenerateRoute(
      RouteSettings(name: Routes.editStudent, arguments: page.value.detail),
    ) as MaterialPageRoute<dynamic>;
    expect(editRoute.builder(ctx), isA<AfterLoginCheck>());

    final forgotRoute = onGenerateRoute(const RouteSettings(name: Routes.forgotPassword)) as MaterialPageRoute<dynamic>;
    expect(forgotRoute.builder(ctx), isNot(isA<AfterLoginCheck>()));
  });
}
