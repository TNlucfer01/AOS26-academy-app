// AOS26: the log of messages sent to this academy's families (ticket #21),
// opened from Profile. The server searches (#98): student name, test name or
// what the message was, so the app sends the words and shows what comes back.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

class FamilyMessagesViewModel extends ChangeNotifier with SearchQuery {
  FamilyMessagesViewModel({
    required StudentsRepository studentsRepository,
    this.searchDelay = const Duration(milliseconds: 350),
  }) {
    load = ScreenLoader<List<FamilyMessage>>(() => studentsRepository.getFamilyMessages(search: searchQuery));
  }

  /// How long typing must pause before the search is sent.
  final Duration searchDelay;

  late final ScreenLoader<List<FamilyMessage>> load;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;

  /// The messages the server sent back for the current search.
  List<FamilyMessage> get messages => load.value ?? const [];

  /// True when nothing has been sent at all (not just no search matches).
  bool get noneSent => messages.isEmpty && searchQuery.trim().isEmpty;

  Timer? _debounce;

  @override
  void search(String text) {
    super.search(text);
    _debounce?.cancel();
    _debounce = Timer(searchDelay, load.execute);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    load.dispose();
    super.dispose();
  }
}
