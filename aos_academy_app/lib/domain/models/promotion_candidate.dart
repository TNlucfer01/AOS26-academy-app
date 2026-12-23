// AOS26: who can be promoted, for the screens that pick students outside the
// Promote tab (#136). The Promote tab trusts the
// server's own `canPromote`.

import 'level.dart';
import 'promote.dart';

/// Level 8 is the top: students there have nowhere to move up to.
const topLevel = 8;

/// A student from a list that shows id, name and level. Only an active
/// student below the top level can be promoted.
PromoteStudent promotionCandidate({
  required int id,
  required String name,
  required int level,
  required bool active,
  String? levelName,
}) =>
    PromoteStudent(
      id: id,
      name: name,
      level: level,
      levelName: levelName ?? levelNameOf(level),
      tests: 0,
      canPromote: active && level < topLevel,
    );
