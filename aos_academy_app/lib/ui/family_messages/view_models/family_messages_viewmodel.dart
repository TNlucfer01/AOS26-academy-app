// AOS26: the log of messages sent to this academy's families (ticket #21),
// opened from the Promote tab. What it should hold is still an open
// question; today it shows every message the server sent about a student.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';

class FamilyMessagesViewModel extends ChangeNotifier {
  FamilyMessagesViewModel({required StudentsRepository studentsRepository}) {
    load = ScreenLoader<List<FamilyMessage>>(studentsRepository.getFamilyMessages);
  }

  late final ScreenLoader<List<FamilyMessage>> load;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  List<FamilyMessage> get messages => load.value ?? const [];

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
