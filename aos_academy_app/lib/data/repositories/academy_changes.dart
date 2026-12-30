// AOS26: the one place that says what an action makes out of date. Each
// repository action names the facts it changes; every repository whose screens
// show one of those facts then tells its listeners, once.

import 'package:flutter/foundation.dart';

import '../../utils/result.dart';

/// What the screens show, and an action can make out of date.
enum Fact {
  /// The students and their levels.
  students,

  /// The student groups, and who is in each (AD-38).
  groups,

  /// The assessments, their students and results.
  assessments,

  /// Competition entries, paid or not, and the seats left.
  entries,

  /// The package, students used, credits and payments.
  plan,

  /// Messages sent to families.
  messages,
}

/// Shared by every repository (config/dependencies.dart).
class AcademyChanges extends ChangeNotifier {
  Set<Fact> _facts = const {};

  /// The facts of the change being told now.
  Set<Fact> get facts => _facts;

  void tell(Set<Fact> facts) {
    _facts = facts;
    notifyListeners();
  }
}

/// A repository whose listeners reload when one of the facts it [shows] changes.
abstract class AcademyRepository extends ChangeNotifier {
  AcademyRepository(this.changes, {required this.shows}) {
    changes.addListener(_onChange);
  }

  @protected
  final AcademyChanges changes;
  final Set<Fact> shows;

  void _onChange() {
    if (changes.facts.any(shows.contains)) onChanged();
  }

  @protected
  void onChanged() => notifyListeners();

  /// Tells that [facts] changed, once [call] has worked.
  @protected
  Future<Result<T>> changing<T>(Set<Fact> facts, Future<Result<T>> call) async {
    final result = await call;
    if (result is Ok<T>) changes.tell(facts);
    return result;
  }

  @override
  void dispose() {
    changes.removeListener(_onChange);
    super.dispose();
  }
}
