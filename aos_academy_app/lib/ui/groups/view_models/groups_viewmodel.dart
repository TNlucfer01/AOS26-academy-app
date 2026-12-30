// AOS26: Groups (AD-38), opened from Students: each group with its students and
// how it is doing. Reloads after one is made, changed or deleted.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/groups/groups_repository.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class GroupsViewModel extends ChangeNotifier {
  GroupsViewModel({required GroupsRepository groupsRepository}) {
    load = ScreenLoader<GroupList>(groupsRepository.getGroups, reloadOn: groupsRepository);
  }

  late final ScreenLoader<GroupList> load;

  /// Null before the first load.
  List<StudentGroup>? get groups => load.value?.groups;
  String? get loadError => load.errorMessage;

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
