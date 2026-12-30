// AOS26: which services and repositories the app is built from (dependency
// injection with package:provider, as in Flutter's Compass sample).
//
// Services talk to the outside world (the backend, the phone's secure
// storage, other apps). Repositories hold the app's data and are what view
// models use. Tests swap the services for the fakes in testing/fakes.

import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/academy_changes.dart';
import '../data/repositories/alerts/alerts_repository.dart';
import '../data/repositories/assessments/assessments_repository.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/competitions/competitions_repository.dart';
import '../data/repositories/groups/groups_repository.dart';
import '../data/repositories/home/home_repository.dart';
import '../data/repositories/payments/payments_repository.dart';
import '../data/repositories/plan/plan_repository.dart';
import '../data/repositories/students/students_repository.dart';
import '../data/services/api/api_client.dart';
import '../data/services/external_link_service.dart';
import '../data/services/file_picker_service.dart';
import '../data/services/file_save_service.dart';
import '../data/services/phone_alert_service.dart';
import '../data/services/token_storage_service.dart';

/// Services for a real phone, talking to the backend at [apiBaseUrl].
List<SingleChildWidget> remoteServices({required String apiBaseUrl}) => [
      Provider<ApiClient>(create: (_) => ApiClient(baseUrl: apiBaseUrl)),
      Provider<TokenStorageService>(create: (_) => SecureTokenStorageService()),
      Provider<ExternalLinkService>(create: (_) => UrlLauncherLinkService()),
      Provider<PhoneAlertService>(create: (_) => FirebasePhoneAlertService()),
      Provider<FilePickerService>(create: (_) => SystemFilePickerService()),
      Provider<FileSaveService>(create: (_) => AndroidFileSaveService()),
    ];

/// Repositories, built from whichever services are provided above them.
List<SingleChildWidget> repositories() => [
      ChangeNotifierProvider<AuthRepository>(
        create: (context) => AuthRepository(
          apiClient: context.read<ApiClient>(),
          tokenStorage: context.read<TokenStorageService>(),
          links: context.read<ExternalLinkService>(),
        )..start(),
      ),
      ChangeNotifierProvider<AlertsRepository>(
        create: (context) => AlertsRepository(
          apiClient: context.read<ApiClient>(),
          alerts: context.read<PhoneAlertService>(),
          auth: context.read<AuthRepository>(),
        ),
      ),
      ChangeNotifierProvider<AcademyChanges>(create: (_) => AcademyChanges()),
      ChangeNotifierProvider<StudentsRepository>(
        create: (context) => StudentsRepository(
          apiClient: context.read<ApiClient>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
      ChangeNotifierProvider<GroupsRepository>(
        create: (context) => GroupsRepository(
          apiClient: context.read<ApiClient>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
      Provider<PaymentsRepository>(
        create: (context) => PaymentsRepository(
          apiClient: context.read<ApiClient>(),
          links: context.read<ExternalLinkService>(),
          files: context.read<FileSaveService>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
      ChangeNotifierProvider<CompetitionsRepository>(
        create: (context) => CompetitionsRepository(
          apiClient: context.read<ApiClient>(),
          paymentsRepository: context.read<PaymentsRepository>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
      ChangeNotifierProvider<AssessmentsRepository>(
        create: (context) => AssessmentsRepository(
          apiClient: context.read<ApiClient>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
      ChangeNotifierProvider<PlanRepository>(
        create: (context) => PlanRepository(
          apiClient: context.read<ApiClient>(),
          paymentsRepository: context.read<PaymentsRepository>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
      ChangeNotifierProvider<HomeRepository>(
        create: (context) => HomeRepository(
          apiClient: context.read<ApiClient>(),
          authRepository: context.read<AuthRepository>(),
          changes: context.read<AcademyChanges>(),
        ),
      ),
    ];
