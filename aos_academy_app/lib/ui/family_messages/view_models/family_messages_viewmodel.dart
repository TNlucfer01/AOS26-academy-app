// AOS26: the log of messages sent to this academy's families (ticket #21),
// opened from Profile. The server searches (#98): student name, test name or
// what the message was, and filters by kind and date, so the app sends what was
// picked and shows what comes back. The list comes in parts of whole sends.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/academy_changes.dart';
import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/command.dart';
import '../../../utils/dates.dart';
import '../../../utils/result.dart';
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
  }) : _students = studentsRepository {
    load = ScreenLoader<FamilyMessagesPart>(
      () => _part(null),
      reloadOn: studentsRepository.when(const {Fact.messages, Fact.students}),
      onValue: (first) => _parts = [first],
    );
    showOlder = Command0<void>(_showOlder);
  }

  final StudentsRepository _students;

  /// How long typing must pause before the search is sent.
  final Duration searchDelay;

  late final ScreenLoader<FamilyMessagesPart> load;

  /// "Show older messages": the next part, under the ones on the screen.
  late final Command0<void> showOlder;

  List<FamilyMessagesPart> _parts = const [];

  bool get loaded => load.loaded;
  String? get loadError => load.errorMessage;

  /// True when the server has more than what is on the screen.
  bool get hasOlder => _parts.isNotEmpty && _parts.last.older != null;

  Future<Result<FamilyMessagesPart>> _part(int? olderThan) => _students.getFamilyMessages(
        search: searchQuery,
        kind: kind,
        from: _since(clock()),
        olderThan: olderThan,
      );

  Future<Result<void>> _showOlder() async {
    final shown = _parts;
    final result = await _part(shown.last.older);
    // Loaded again meanwhile: this part belongs to the list from before.
    if (result case Ok(:final value) when identical(_parts, shown)) _parts = [...shown, value];
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  /// The messages of each send, the newest send first. Which ones belong
  /// together is the server's answer (sendId).
  List<List<FamilyMessage>> get groupedMessages {
    final sends = <int, List<FamilyMessage>>{};
    for (final part in _parts) {
      for (final m in part.messages) {
        (sends[m.sendId] ??= []).add(m);
      }
    }
    return sends.values.toList();
  }

  /// Every kind of message there is, for the "All kinds" filter.
  List<String> get kinds => load.value?.kinds ?? const [];

  /// One kind ("Assessment sent"), or null for all kinds.
  String? kind;

  /// How far back to show: null for any date, else today, 7 or 30 days.
  MessageDates dates = MessageDates.any;

  /// The time now, so tests can fix it.
  DateTime Function() clock = DateTime.now;

  void chooseKind(String? value) {
    kind = value;
    notifyListeners();
    load.execute();
  }

  void chooseDates(MessageDates value) {
    dates = value;
    notifyListeners();
    load.execute();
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
  bool get noneSent =>
      groupedMessages.isEmpty && searchQuery.trim().isEmpty && kind == null && dates == MessageDates.any;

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
    showOlder.dispose();
    super.dispose();
  }
}
