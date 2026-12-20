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

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  void search(String text) {
    if (text == _searchQuery) return;
    _searchQuery = text;
    notifyListeners();
  }

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;
  List<FamilyMessage> get allMessages => load.value ?? const [];

  List<FamilyMessage> get messages {
    final all = allMessages;
    final needle = _searchQuery.trim().toLowerCase();
    if (needle.isEmpty) return all;
    return [
      for (final m in all)
        if (m.studentName.toLowerCase().contains(needle) ||
            m.triggerWords.toLowerCase().contains(needle) ||
            m.recipient.toLowerCase().contains(needle) ||
            m.channelWords.toLowerCase().contains(needle))
          m,
    ];
  }

  @override
  void dispose() {
    load.dispose();
    super.dispose();
  }
}
