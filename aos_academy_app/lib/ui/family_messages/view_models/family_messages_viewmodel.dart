// AOS26: the log of messages sent to this academy's families (ticket #21),
// opened from Profile. The server searches (#98): student name, test name or
// what the message was, so the app sends the words and shows what comes back.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/academy_changes.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/dates.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import '../../core/search_query.dart';

/// The date filter on Messages (#142).
enum MessageDates {
  any('Any date'),
  today('Today'),
  week('Last 7 days'),
  month('Last 30 days');

  const MessageDates(this.words);

  final String words;
}

class FamilyMessagesViewModel extends ChangeNotifier with SearchQuery {
  FamilyMessagesViewModel({
    required StudentsRepository studentsRepository,
    this.searchDelay = const Duration(milliseconds: 350),
  }) {
    load = ScreenLoader<List<FamilyMessage>>(
      () => studentsRepository.getFamilyMessages(search: searchQuery),
      reloadOn: studentsRepository.when(const {Fact.messages, Fact.students}),
    );
  }

  /// How long typing must pause before the search is sent.
  final Duration searchDelay;

  late final ScreenLoader<List<FamilyMessage>> load;

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;

  /// The messages the server sent back for the current search, cut down by
  /// the kind and date filters (#142).
  List<FamilyMessage> get messages {
    final all = load.value ?? const <FamilyMessage>[];
    final since = _since(clock());
    return [
      for (final m in all)
        if ((kind == null || m.triggerWords == kind) && (since == null || !toIst(m.createdAt).isBefore(since))) m,
    ];
  }

  /// Messages grouped by each send (same kind, subject/about, and IST day),
  /// matching the redesign. Two announcements to one audience on one day differ
  /// only in their text (#140).
  List<List<FamilyMessage>> get groupedMessages {
    final groups = <String, List<FamilyMessage>>{};
    for (final m in messages) {
      final d = toIst(m.createdAt);
      final aboutKey = (m.about ?? m.subject ?? '').trim();
      final text = m.kind == FamilyMessageKind.announcement ? m.text : '';
      final key = aboutKey.isEmpty
          ? 'single-${m.id}'
          : '${m.triggerWords}|$aboutKey|${d.year}-${d.month}-${d.day}|$text';
      (groups[key] ??= []).add(m);
    }
    return groups.values.toList();
  }

  /// Every kind of message loaded, for the "All kinds" filter.
  List<String> get kinds => {for (final m in load.value ?? const <FamilyMessage>[]) m.triggerWords}.toList()..sort();

  /// One kind ("Assessment sent"), or null for all kinds.
  String? kind;

  /// How far back to show: null for any date, else today, 7 or 30 days.
  MessageDates dates = MessageDates.any;

  /// The time now, so tests can fix it.
  DateTime Function() clock = DateTime.now;

  void chooseKind(String? value) {
    kind = value;
    notifyListeners();
  }

  void chooseDates(MessageDates value) {
    dates = value;
    notifyListeners();
  }

  /// The start of the window, in India time like the rest of the app.
  DateTime? _since(DateTime now) {
    final n = toIst(now);
    final today = DateTime.utc(n.year, n.month, n.day);
    return switch (dates) {
      MessageDates.any => null,
      MessageDates.today => today,
      MessageDates.week => today.subtract(const Duration(days: 6)),
      MessageDates.month => today.subtract(const Duration(days: 29)),
    };
  }

  /// True when nothing has been sent at all (not just no matches).
  bool get noneSent => (load.value ?? const []).isEmpty && searchQuery.trim().isEmpty;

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
