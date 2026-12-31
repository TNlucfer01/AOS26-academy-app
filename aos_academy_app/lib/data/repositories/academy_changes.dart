// AOS26: the one place that says what an action makes out of date. Each
// repository action names the facts it changes; every repository whose screens
// show one of those facts then tells its listeners, once.

import 'package:flutter/foundation.dart';

import '../../utils/result.dart';

/// What the screens show, and an action can make out of date.
enum Fact {
  /// The students and their levels.
  students,

  /// The student groups, and who is in each (AD-39).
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

/// Tells its listeners only when one of [_facts] changes.
class _WhenChanged implements Listenable {
  _WhenChanged(this._changes, this._facts);

  final AcademyChanges _changes;
  final Set<Fact> _facts;
  final Map<VoidCallback, VoidCallback> _heard = {};

  @override
  void addListener(VoidCallback listener) {
    void hear() {
      if (_changes.facts.any(_facts.contains)) listener();
    }

    _heard[listener] = hear;
    _changes.addListener(hear);
  }

  @override
  void removeListener(VoidCallback listener) {
    if (_heard.remove(listener) case final hear?) _changes.removeListener(hear);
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

  /// For one screen's loader: what that screen shows, where it is not what
  /// all of this repository's screens show.
  Listenable when(Set<Fact> facts) => _WhenChanged(changes, facts);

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
