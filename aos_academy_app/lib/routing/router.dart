// AOS26: builds the screens opened by name (Navigator.pushNamed).
//
// The first screen is chosen by the login state (ui/startup/widgets/
// auth_gate.dart); everything opened on top of it is listed here, so each
// screen gets its view model from the repositories in one place, guarded by
// AfterLoginCheck by default (only public routes opt out).

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/services/external_link_service.dart';
import '../data/services/file_picker_service.dart';
import '../data/services/file_save_service.dart';
import '../data/repositories/assessments/assessments_repository.dart';
import '../data/repositories/auth/auth_repository.dart';
import '../data/repositories/competitions/competitions_repository.dart';
import '../data/repositories/groups/groups_repository.dart';
import '../data/repositories/payments/payments_repository.dart';
import '../data/repositories/plan/plan_repository.dart';
import '../data/repositories/students/students_repository.dart';
import '../domain/models/competition.dart';
import '../domain/models/student_page.dart';
import '../ui/add_student/view_models/add_student_viewmodel.dart';
import '../ui/add_student/widgets/add_student_screen.dart';
import '../ui/addons/view_models/addons_viewmodel.dart';
import '../ui/addons/widgets/addons_screen.dart';
import '../ui/approve_all/view_models/approve_all_viewmodel.dart';
import '../ui/approve_all/widgets/approve_all_screen.dart';
import '../ui/assessment_results/view_models/assessment_results_viewmodel.dart';
import '../ui/assessment_results/widgets/assessment_results_screen.dart';
import '../ui/attempt_review/view_models/attempt_review_viewmodel.dart';
import '../ui/attempt_review/widgets/attempt_review_screen.dart';
import '../ui/auth/forgot_password/view_models/forgot_password_viewmodel.dart';
import '../ui/auth/forgot_password/widgets/forgot_password_screen.dart';
import '../ui/change_password/view_models/change_password_viewmodel.dart';
import '../ui/change_package/view_models/change_package_viewmodel.dart';
import '../ui/change_package/widgets/change_package_screen.dart';
import '../ui/change_password/widgets/change_password_screen.dart';
import '../ui/competition_results/view_models/competition_results_viewmodel.dart';
import '../ui/competition_results/widgets/competition_results_screen.dart';
import '../ui/competitions/view_models/competition_viewmodel.dart';
import '../ui/competitions/widgets/competition_screen.dart';
import '../ui/core/ui/owned_viewmodel.dart';
import '../ui/edit_student/view_models/edit_student_viewmodel.dart';
import '../ui/edit_student/widgets/edit_student_screen.dart';
import '../ui/family_messages/view_models/family_messages_viewmodel.dart';
import '../ui/family_messages/widgets/family_messages_screen.dart';
import '../ui/groups/view_models/group_form_viewmodel.dart';
import '../ui/groups/view_models/group_viewmodel.dart';
import '../ui/groups/view_models/groups_viewmodel.dart';
import '../ui/groups/widgets/group_form_screen.dart';
import '../ui/groups/widgets/group_screen.dart';
import '../ui/groups/widgets/groups_screen.dart';
import '../ui/import_students/view_models/import_students_viewmodel.dart';
import '../ui/import_students/widgets/import_students_screen.dart';
import '../ui/new_assessment/view_models/new_assessment_viewmodel.dart';
import '../ui/new_assessment/widgets/new_assessment_screen.dart';
import '../ui/payment/view_models/payment_viewmodel.dart';
import '../ui/payment/widgets/payment_screen.dart';
import '../ui/plan/view_models/plan_viewmodel.dart';
import '../ui/plan/widgets/plan_screen.dart';
import '../ui/profile/view_models/profile_viewmodel.dart';
import '../ui/profile/widgets/profile_screen.dart';
import '../ui/register_students/view_models/register_students_viewmodel.dart';
import '../ui/renew/view_models/renew_viewmodel.dart';
import '../ui/renew/widgets/renew_screen.dart';
import '../ui/register_students/widgets/register_students_screen.dart';
import '../ui/startup/widgets/after_login_check.dart';
import '../ui/student_page/view_models/student_page_viewmodel.dart';
import '../ui/student_page/widgets/student_page_screen.dart';
import '../ui/promote/view_models/promote_viewmodel.dart';
import '../ui/promote/widgets/promote_screen.dart';
import 'routes.dart';

typedef _RouteEntry = Route<dynamic>? Function(RouteSettings settings);

// Matches route names in order. Returning null lets Flutter fall back to the
// first screen (for example on an old link or Edit student after a refresh).
final List<_RouteEntry> _routes = [
  _idRoute<void>(
    Routes.studentIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => StudentPageViewModel(
        studentsRepository: c.read<StudentsRepository>(),
        groupsRepository: c.read<GroupsRepository>(),
        studentId: id,
        links: c.read<ExternalLinkService>(),
      ),
      builder: (vm) => StudentPageScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.groupIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => GroupViewModel(groupsRepository: c.read<GroupsRepository>(), groupId: id),
      builder: (vm) => GroupScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.editGroupIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => GroupFormViewModel(groupsRepository: c.read<GroupsRepository>(), groupId: id),
      builder: (vm) => GroupFormScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.groups,
    (context, _) => OwnedViewModel(
      create: (c) => GroupsViewModel(groupsRepository: c.read<GroupsRepository>()),
      builder: (vm) => GroupsScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.newGroup,
    (context, _) => OwnedViewModel(
      create: (c) => GroupFormViewModel(groupsRepository: c.read<GroupsRepository>()),
      builder: (vm) => GroupFormScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.competitionIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => CompetitionViewModel(
        competitionsRepository: c.read<CompetitionsRepository>(),
        competitionId: id,
        links: c.read<ExternalLinkService>(),
      ),
      builder: (vm) => CompetitionScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.competitionResultsIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => CompetitionResultsViewModel(
        competitionsRepository: c.read<CompetitionsRepository>(),
        competitionId: id,
      ),
      builder: (vm) => CompetitionResultsScreen(viewModel: vm),
    ),
  ),
  _idRoute<RegisterResult>(
    Routes.registerStudentsIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => RegisterStudentsViewModel(
        competitionsRepository: c.read<CompetitionsRepository>(),
        groupsRepository: c.read<GroupsRepository>(),
        competitionId: id,
      ),
      builder: (vm) => RegisterStudentsScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.paymentIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => PaymentViewModel(paymentsRepository: c.read<PaymentsRepository>(), paymentId: id),
      builder: (vm) => PaymentScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.draftAssessmentIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => NewAssessmentViewModel(
        assessmentsRepository: c.read<AssessmentsRepository>(),
        groupsRepository: c.read<GroupsRepository>(),
        assessmentId: id,
      ),
      builder: (vm) => NewAssessmentScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.assessmentIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => AssessmentResultsViewModel(
        assessmentsRepository: c.read<AssessmentsRepository>(),
        groupsRepository: c.read<GroupsRepository>(),
        assessmentId: id,
      ),
      builder: (vm) => AssessmentResultsScreen(viewModel: vm),
    ),
  ),
  _idRoute<void>(
    Routes.attemptIdIn,
    (context, id) => OwnedViewModel(
      create: (c) => AttemptReviewViewModel(
        assessmentsRepository: c.read<AssessmentsRepository>(),
        attemptId: id,
      ),
      builder: (vm) => AttemptReviewScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.profile,
    (context, _) => OwnedViewModel(
      create: (c) => ProfileViewModel(authRepository: c.read<AuthRepository>()),
      builder: (vm) => ProfileScreen(viewModel: vm),
    ),
  ),
  _exactRoute<bool>(
    Routes.changePassword,
    (context, _) => OwnedViewModel(
      create: (c) => ChangePasswordViewModel(authRepository: c.read<AuthRepository>()),
      builder: (vm) => ChangePasswordScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.forgotPassword,
    (context, settings) => OwnedViewModel(
      create: (c) => ForgotPasswordViewModel(
        authRepository: c.read<AuthRepository>(),
        email: settings.arguments as String? ?? '',
      ),
      builder: (vm) => ForgotPasswordScreen(viewModel: vm),
    ),
    requiresLogin: false,
  ),
  _exactRoute<void>(
    Routes.plan,
    (context, _) => OwnedViewModel(
      create: (c) => PlanViewModel(
        planRepository: c.read<PlanRepository>(),
        paymentsRepository: c.read<PaymentsRepository>(),
      ),
      builder: (vm) => PlanScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.renew,
    (context, _) => OwnedViewModel(
      create: (c) => RenewViewModel(planRepository: c.read<PlanRepository>()),
      builder: (vm) => RenewScreen(viewModel: vm),
    ),
  ),
  _exactRoute<String>(
    Routes.changePackage,
    (context, _) => OwnedViewModel(
      create: (c) => ChangePackageViewModel(planRepository: c.read<PlanRepository>()),
      builder: (vm) => ChangePackageScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.addons,
    (context, _) => OwnedViewModel(
      create: (c) => AddonsViewModel(planRepository: c.read<PlanRepository>()),
      builder: (vm) => AddonsScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.promote,
    (context, _) => OwnedViewModel(
      create: (c) => PromoteViewModel(studentsRepository: c.read<StudentsRepository>()),
      builder: (vm) => Scaffold(appBar: AppBar(title: const Text('Promote')), body: PromoteScreen(viewModel: vm)),
    ),
  ),
  _exactRoute<void>(
    Routes.familyMessages,
    (context, _) => OwnedViewModel(
      create: (c) => FamilyMessagesViewModel(studentsRepository: c.read<StudentsRepository>()),
      builder: (vm) => FamilyMessagesScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.addStudent,
    (context, _) => OwnedViewModel(
      create: (c) => AddStudentViewModel(studentsRepository: c.read<StudentsRepository>()),
      builder: (vm) => AddStudentScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.importStudents,
    (context, _) => OwnedViewModel(
      create: (c) => ImportStudentsViewModel(
        studentsRepository: c.read<StudentsRepository>(),
        files: c.read<FilePickerService>(),
        saver: c.read<FileSaveService>(),
      ),
      builder: (vm) => ImportStudentsScreen(viewModel: vm),
    ),
  ),
  _exactRoute<void>(
    Routes.approveAll,
    (context, _) => OwnedViewModel(
      create: (c) => ApproveAllViewModel(studentsRepository: c.read<StudentsRepository>()),
      builder: (vm) => ApproveAllScreen(viewModel: vm),
    ),
  ),
  // After a refresh the StudentDetail is gone, so this matches nothing and
  // the first screen opens, instead of crashing.
  (settings) => settings.name == Routes.editStudent && settings.arguments is StudentDetail
      ? _buildRoute<void>(
          settings,
          (_) => OwnedViewModel(
            create: (c) => EditStudentViewModel(
              studentsRepository: c.read<StudentsRepository>(),
              detail: settings.arguments! as StudentDetail,
            ),
            builder: (vm) => EditStudentScreen(viewModel: vm),
          ),
        )
      : null,
  _exactRoute<void>(
    Routes.newAssessment,
    (context, _) => OwnedViewModel(
      create: (c) => NewAssessmentViewModel(
        assessmentsRepository: c.read<AssessmentsRepository>(),
        groupsRepository: c.read<GroupsRepository>(),
      ),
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
      return _buildRoute<T>(settings, (context) => build(context, id));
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
  bool requiresLogin = true,
}) =>
    MaterialPageRoute<T>(
      settings: settings,
      builder: requiresLogin ? (_) => AfterLoginCheck(builder: builder) : builder,
    );
