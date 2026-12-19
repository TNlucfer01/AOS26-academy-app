// AOS26: builds the screens opened by name (Navigator.pushNamed).
//
// The first screen is chosen by the login state (ui/startup/widgets/
// auth_gate.dart); everything opened on top of it is listed here, so each
// screen gets its view model from the repositories in one place.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/repositories/assessments/assessments_repository.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/competitions/competitions_repository.dart';
import '../data/repositories/payments/payments_repository.dart';
import '../data/repositories/profile/profile_repository.dart';
import '../data/repositories/students/students_repository.dart';
import '../data/services/external_link_service.dart';
import '../ui/assessment_results/view_models/assessment_results_viewmodel.dart';
import '../ui/assessment_results/widgets/assessment_results_screen.dart';
import '../ui/auth/forgot_password/view_models/forgot_password_viewmodel.dart';
import '../ui/auth/forgot_password/widgets/forgot_password_screen.dart';
import '../ui/add_student/view_models/add_student_viewmodel.dart';
import '../ui/add_student/widgets/add_student_screen.dart';
import '../ui/change_password/view_models/change_password_viewmodel.dart';
import '../ui/change_password/widgets/change_password_screen.dart';
import '../ui/competitions/view_models/competition_viewmodel.dart';
import '../ui/competitions/widgets/competition_screen.dart';
import '../ui/new_assessment/view_models/new_assessment_viewmodel.dart';
import '../ui/new_assessment/widgets/new_assessment_screen.dart';
import '../ui/payment/view_models/payment_viewmodel.dart';
import '../ui/payment/widgets/payment_screen.dart';
import '../ui/plan/widgets/plan_screen.dart';
import '../domain/models/student_page.dart';
import '../domain/models/competition.dart';
import '../ui/edit_student/view_models/edit_student_viewmodel.dart';
import '../ui/edit_student/widgets/edit_student_screen.dart';
import '../ui/profile/view_models/profile_viewmodel.dart';
import '../ui/register_students/view_models/register_students_viewmodel.dart';
import '../ui/register_students/widgets/register_students_screen.dart';
import '../ui/student_page/view_models/student_page_viewmodel.dart';
import '../ui/student_page/widgets/student_page_screen.dart';
import '../ui/profile/widgets/profile_screen.dart';
import '../ui/startup/widgets/after_login_check.dart';
import 'routes.dart';

// A name that matches nothing returns null. When the browser opens such a URL
// (a refresh on an old link), Flutter falls back to the first screen.
Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  final name = settings.name;
  // Screens with the id in the name. They can open straight from a URL, so
  // each waits for the saved login first.
  if (Routes.studentIdIn(name) case final id?) {
    return _afterLogin<void>(
      settings,
      (context) => StudentPageScreen(
        viewModel: StudentPageViewModel(studentsRepository: context.read<StudentsRepository>(), studentId: id),
      ),
    );
  }
  if (Routes.competitionIdIn(name) case final id?) {
    return _afterLogin<void>(
      settings,
      (context) => CompetitionScreen(
        viewModel: CompetitionViewModel(
          competitionsRepository: context.read<CompetitionsRepository>(),
          links: context.read<ExternalLinkService>(),
          competitionId: id,
        ),
      ),
    );
  }
  if (Routes.registerStudentsIdIn(name) case final id?) {
    return _afterLogin<RegisterResult>(
      settings,
      (context) => RegisterStudentsScreen(
        viewModel: RegisterStudentsViewModel(
          competitionsRepository: context.read<CompetitionsRepository>(),
          links: context.read<ExternalLinkService>(),
          competitionId: id,
        ),
      ),
    );
  }
  if (Routes.paymentIdIn(name) case final id?) {
    return _afterLogin<void>(
      settings,
      (context) => PaymentScreen(
        viewModel: PaymentViewModel(
          paymentsRepository: context.read<PaymentsRepository>(),
          competitionsRepository: context.read<CompetitionsRepository>(),
          paymentId: id,
        ),
      ),
    );
  }
  if (Routes.draftAssessmentIdIn(name) case final id?) {
    return _afterLogin<void>(
      settings,
      (context) => NewAssessmentScreen(
        viewModel: NewAssessmentViewModel(
          assessmentsRepository: context.read<AssessmentsRepository>(),
          assessmentId: id,
        ),
      ),
    );
  }
  if (Routes.assessmentIdIn(name) case final id?) {
    return _afterLogin<void>(
      settings,
      (context) => AssessmentResultsScreen(
        viewModel: AssessmentResultsViewModel(
          assessmentsRepository: context.read<AssessmentsRepository>(),
          assessmentId: id,
        ),
      ),
    );
  }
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
    Routes.addStudent => MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => AddStudentScreen(
          viewModel: AddStudentViewModel(studentsRepository: context.read<StudentsRepository>()),
        ),
      ),
    // After a refresh the StudentDetail is gone, so this matches nothing and
    // the first screen opens, instead of crashing.
    Routes.editStudent when settings.arguments is StudentDetail => MaterialPageRoute<void>(
        settings: settings,
        builder: (context) => EditStudentScreen(
          viewModel: EditStudentViewModel(
            studentsRepository: context.read<StudentsRepository>(),
            detail: settings.arguments! as StudentDetail,
          ),
        ),
      ),
    Routes.newAssessment => _afterLogin<void>(
        settings,
        (context) => NewAssessmentScreen(
          viewModel: NewAssessmentViewModel(assessmentsRepository: context.read<AssessmentsRepository>()),
        ),
      ),
    _ => null,
  };
}

MaterialPageRoute<T> _afterLogin<T>(RouteSettings settings, WidgetBuilder builder) =>
    MaterialPageRoute<T>(settings: settings, builder: (_) => AfterLoginCheck(builder: builder));
