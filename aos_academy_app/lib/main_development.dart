// AOS26: Academy app against the backend running on this PC
// (`npm run dev` in back/ of TNlucfer01/AOS26).
//
//   flutter run -t lib/main_development.dart

import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/dependencies.dart';
import 'config/environment.dart';
import 'main.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(
    MultiProvider(
      providers: [
        ...remoteServices(apiBaseUrl: Environment.developmentApiUrl),
        ...repositories(),
      ],
      child: const AcademyApp(),
    ),
  );
}
