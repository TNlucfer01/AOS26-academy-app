// AOS26: one group's page (AD-38): how it is doing, its students, and Delete.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/groups/groups_repository.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/command.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class GroupViewModel extends ChangeNotifier {
  GroupViewModel({required GroupsRepository groupsRepository, required this.groupId}) {
    delete = Command0<void>(() => groupsRepository.delete(groupId));
    // After a delete the page is gone: don't ask for it again.
    load = ScreenLoader<GroupPage>(
      () => groupsRepository.getGroup(groupId),
      reloadOn: groupsRepository,
      shouldReload: () => !delete.running && !delete.completed,
    );
  }

  final int groupId;
  late final ScreenLoader<GroupPage> load;
  late final Command0<void> delete;

  /// Null before the first load.
  GroupPage? get page => load.value;
  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    delete.dispose();
    super.dispose();
  }
}
