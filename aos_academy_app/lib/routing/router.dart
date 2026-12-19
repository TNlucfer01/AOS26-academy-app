// AOS26: builds the screens opened by name (Navigator.pushNamed).
//
// The first screen is chosen by the login state (ui/startup/widgets/
// auth_gate.dart); everything opened on top of it is listed here, so each
// screen gets its view model from the repositories in one place, guarded by
// AfterLoginCheck by default (only public routes opt out).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/repositories/assessments/assessments_repository.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/competitions/competitions_repository.dart';
import '../data/repositories/payments/payments_repository.dart';
import '../data/repositories/students/students_repository.dart';
import '../data/services/external_link_service.dart';
import '../domain/models/competition.dart';
import '../domain/models/student_page.dart';
import '../ui/add_student/view_models/add_student_viewmodel.dart';
import '../ui/add_student/widgets/add_student_screen.dart';
import '../ui/assessment_results/view_models/assessment_results_viewmodel.dart';
import '../ui/assessment_results/widgets/assessment_results_screen.dart';
import '../ui/auth/forgot_password/view_models/forgot_password_viewmodel.dart';
import '../ui/auth/forgot_password/widgets/forgot_password_screen.dart';
import '../ui/change_password/view_models/change_password_viewmodel.dart';
import '../ui/change_password/widgets/change_password_screen.dart';
import '../ui/competitions/view_models/competition_viewmodel.dart';
import '../ui/competitions/widgets/competition_screen.dart';
import '../ui/edit_student/view_models/edit_student_viewmodel.dart';
import '../ui/edit_student/widgets/edit_student_screen.dart';
import '../ui/new_assessment/view_models/new_assessment_viewmodel.dart';
import '../ui/new_assessment/widgets/new_assessment_screen.dart';
import '../ui/payment/view_models/payment_viewmodel.dart';
import '../ui/payment/widgets/payment_screen.dart';
import '../ui/plan/widgets/plan_screen.dart';
import '../ui/profile/view_models/profile_viewmodel.dart';
import '../ui/profile/widgets/profile_screen.dart';
import '../ui/register_students/view_models/register_students_viewmodel.dart';
import '../ui/register_students/widgets/register_students_screen.dart';
import '../ui/startup/widgets/after_login_check.dart';
import '../ui/student_page/view_models/student_page_viewmodel.dart';
import '../ui/student_page/widgets/student_page_screen.dart';
import 'routes.dart';

typedef _RouteEntry = Route<dynamic>? Function(RouteSettings settings);

// Matches route names in order. Returning null lets Flutter fall back to the
// first screen (for example on an old link or Edit student after a refresh).
final List<_RouteEntry> _routes = [
  _idRoute<void>(
    Routes.studentIdIn,
    (context, id) => _owned(
      create: (c) => StudentPageViewModel(studentsRepository: c.read<StudentsRepository>(), studentId: id),
      builder: (vm) => StudentPageScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.competitionIdIn,
    (context, id) => _owned(
      create: (c) => CompetitionViewModel(competitionsRepository: c.read<CompetitionsRepository>(), competitionId: id),
      builder: (vm) => CompetitionScreen(viewModel: vm),
    ),
  ),
  _idRoute<RegisterResult>(
    Routes.registerStudentsIdIn,
    (context, id) => _owned(
      create: (c) => RegisterStudentsViewModel(
        competitionsRepository: c.read<CompetitionsRepository>(),
        competitionId: id,
      ),
      builder: (vm) => RegisterStudentsScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.paymentIdIn,
    (context, id) => _owned(
      create: (c) => PaymentViewModel(paymentsRepository: c.read<PaymentsRepository>(), paymentId: id),
      builder: (vm) => PaymentScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.draftAssessmentIdIn,
    (context, id) => _owned(
      create: (c) => NewAssessmentViewModel(assessmentsRepository: c.read<AssessmentsRepository>(), assessmentId: id),
      builder: (vm) => NewAssessmentScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.assessmentIdIn,
    (context, id) => _owned(
      create: (c) => AssessmentResultsViewModel(
        assessmentsRepository: c.read<AssessmentsRepository>(),
        assessmentId: id,
      ),
      builder: (vm) => AssessmentResultsScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.profile,
    (context, _) => _owned(
      create: (c) => ProfileViewModel(authRepository: c.read<AuthRepository>(), links: c.read<ExternalLinkService>()),
      builder: (vm) => ProfileScreen(viewModel: vm),
    ),
  ),
  _exactRoute<bool>(
    Routes.changePassword,
    (context, _) => ChangePasswordScreen(
      viewModel: ChangePasswordViewModel(authRepository: context.read<AuthRepository>()),
    ),
  ),
  _exactRoute<void>(
    Routes.forgotPassword,
    (context, settings) => ForgotPasswordScreen(
      viewModel: ForgotPasswordViewModel(
        authRepository: context.read<AuthRepository>(),
        email: settings.arguments as String? ?? '',
      ),
    ),
    requiresLogin: false,
  ),
  _exactRoute<void>(Routes.plan, (_, _) => const PlanScreen()),
  _exactRoute<void>(
    Routes.addStudent,
    (context, _) => AddStudentScreen(
      viewModel: AddStudentViewModel(studentsRepository: context.read<StudentsRepository>()),
    ),
  ),
  // After a refresh the StudentDetail is gone, so this matches nothing and
  // the first screen opens, instead of crashing.
  (settings) => settings.name == Routes.editStudent && settings.arguments is StudentDetail
      ? _buildRoute<void>(
          settings,
          (context) => EditStudentScreen(
            viewModel: EditStudentViewModel(
              studentsRepository: context.read<StudentsRepository>(),
              detail: settings.arguments! as StudentDetail,
            ),
          ),
          requiresLogin: true,
        )
      : null,
  _exactRoute<void>(
    Routes.newAssessment,
    (context, _) => _owned(
      create: (c) => NewAssessmentViewModel(assessmentsRepository: c.read<AssessmentsRepository>()),
      builder: (vm) => NewAssessmentScreen(viewModel: vm),
    ),
  ),
];

Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  for (final entry in _routes) {
    final route = entry(settings);
    if (route != null) return route;
  }
  return null;
}

_RouteEntry _idRoute<T>(
  int? Function(String? name) parseId,
  Widget Function(BuildContext context, int id) build,
) =>
    (settings) {
      final id = parseId(settings.name);
      if (id == null) return null;
      return _buildRoute<T>(settings, (context) => build(context, id), requiresLogin: true);
    };

_RouteEntry _exactRoute<T>(
  String name,
  Widget Function(BuildContext context, RouteSettings settings) build, {
  bool requiresLogin = true,
}) =>
    (settings) {
      if (settings.name != name) return null;
      return _buildRoute<T>(settings, (context) => build(context, settings), requiresLogin: requiresLogin);
    };

MaterialPageRoute<T> _buildRoute<T>(
  RouteSettings settings,
  WidgetBuilder builder, {
  required bool requiresLogin,
}) =>
    MaterialPageRoute<T>(
      settings: settings,
      builder: requiresLogin ? (_) => AfterLoginCheck(builder: builder) : builder,
    );

/// Creates a [ChangeNotifier] view model once for a route and disposes it when
/// the route leaves the tree, while keeping screens free of `provider`.
Widget _owned<T extends ChangeNotifier>({
  required T Function(BuildContext context) create,
  required Widget Function(T viewModel) builder,
}) =>
    ChangeNotifierProvider<T>(
      create: create,
      builder: (context, _) => builder(context.read<T>()),
    );
