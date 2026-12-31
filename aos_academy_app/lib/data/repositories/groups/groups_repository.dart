// AOS26: the academy's student groups (AD-39). The screens that show them
// reload when a group, a student or a test changes.

import '../../../domain/models/student_group.dart';
import '../../../utils/result.dart';
import '../../services/api/api_client.dart';
import '../academy_changes.dart';

class GroupsRepository extends AcademyRepository {
  GroupsRepository({required ApiClient apiClient, required AcademyChanges changes})
      : _api = apiClient,
        super(changes, shows: const {Fact.groups, Fact.students, Fact.assessments});

  final ApiClient _api;

  Future<Result<GroupList>> getGroups() => _api.getGroups();

  /// For a screen where groups only help, such as New test: null when they
  /// didn't load or the server is older, and the screen works without them.
  Future<GroupList?> groupsIfAny() async => switch (await _api.getGroups()) {
        Ok(:final value) => value,
        Failure() => null,
      };

  Future<Result<GroupPage>> getGroup(int id) => _api.getGroup(id);

  /// Makes a group ([id] null), or gives it this name; [added] go in, [removed] go out.
  Future<Result<void>> save(
    int? id, {
    required String name,
    required List<int> added,
    required List<int> removed,
  }) =>
      changing({Fact.groups}, _api.saveGroup(id, name: name, added: added, removed: removed));

  /// Its students, their tests and marks stay.
  Future<Result<void>> delete(int id) => changing({Fact.groups}, _api.deleteGroup(id));

  /// Into another group, or out of theirs ([groupId] null).
  Future<Result<void>> moveStudent(int studentId, int? groupId) =>
      changing({Fact.groups}, _api.moveStudentToGroup(studentId, groupId));
}
