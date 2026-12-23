// AOS26: which services and repositories the app is built from (dependency
// injection with package:provider, as in Flutter's Compass sample).
//
// Services talk to the outside world (the backend, the phone's secure
// storage, other apps). Repositories hold the app's data and are what view
// models use. Tests swap the services for the fakes in testing/fakes.

import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/assessments/assessments_repository.dart';
import '../data/repositories/assessments/assessments_repository_remote.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/auth/auth_repository_remote.dart';
import '../data/repositories/competitions/competitions_repository.dart';
import '../data/repositories/competitions/competitions_repository_remote.dart';
import '../data/repositories/home/home_repository.dart';
import '../data/repositories/home/home_repository_remote.dart';
import '../data/repositories/payments/payments_repository.dart';
import '../data/repositories/payments/payments_repository_remote.dart';
import '../data/repositories/plan/plan_repository.dart';
import '../data/repositories/plan/plan_repository_remote.dart';
import '../data/repositories/students/students_repository.dart';
import '../data/repositories/students/students_repository_remote.dart';
import '../data/services/api/api_client.dart';
import '../data/services/external_link_service.dart';
import '../data/services/token_storage_service.dart';

/// Services for a real phone, talking to the backend at [apiBaseUrl].
List<SingleChildWidget> remoteServices({required String apiBaseUrl}) => [
      Provider<ApiClient>(create: (_) => ApiClient(baseUrl: apiBaseUrl)),
      Provider<TokenStorageService>(create: (_) => SecureTokenStorageService()),
      Provider<ExternalLinkService>(create: (_) => UrlLauncherLinkService()),
    ];

/// Repositories, built from whichever services are provided above them.
List<SingleChildWidget> repositories() => [
      ChangeNotifierProvider<AuthRepository>(
        create: (context) => AuthRepositoryRemote(
          apiClient: context.read<ApiClient>(),
          tokenStorage: context.read<TokenStorageService>(),
          links: context.read<ExternalLinkService>(),
        )..start(),
      ),
      ChangeNotifierProvider<StudentsRepository>(
        create: (context) => StudentsRepositoryRemote(apiClient: context.read<ApiClient>()),
      ),
      ChangeNotifierProvider<PaymentsRepository>(
        create: (context) => PaymentsRepositoryRemote(
          apiClient: context.read<ApiClient>(),
          links: context.read<ExternalLinkService>(),
        ),
      ),
      ChangeNotifierProvider<CompetitionsRepository>(
        create: (context) => CompetitionsRepositoryRemote(
          apiClient: context.read<ApiClient>(),
          paymentsRepository: context.read<PaymentsRepository>(),
        ),
      ),
      ChangeNotifierProvider<AssessmentsRepository>(
        create: (context) => AssessmentsRepositoryRemote(apiClient: context.read<ApiClient>()),
      ),
      ChangeNotifierProvider<PlanRepository>(
        create: (context) => PlanRepositoryRemote(
          apiClient: context.read<ApiClient>(),
          paymentsRepository: context.read<PaymentsRepository>(),
          studentsRepository: context.read<StudentsRepository>(),
          assessmentsRepository: context.read<AssessmentsRepository>(),
        ),
      ),
      ChangeNotifierProvider<HomeRepository>(
        create: (context) => HomeRepositoryRemote(
          apiClient: context.read<ApiClient>(),
          authRepository: context.read<AuthRepository>(),
          studentsRepository: context.read<StudentsRepository>(),
          assessmentsRepository: context.read<AssessmentsRepository>(),
          competitionsRepository: context.read<CompetitionsRepository>(),
        ),
      ),
    ];
