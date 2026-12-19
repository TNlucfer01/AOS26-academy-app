// AOS26: abacus levels. Level 0 is Pre-level, then Level 1 to 8, the same as
// the backend (services/question.rules.js LEVELS). The server sends a
// levelName with every level; this is only the fallback and the list for
// forms that have no server list yet.

const allLevels = [0, 1, 2, 3, 4, 5, 6, 7, 8];

String levelNameOf(int level) => level == 0 ? 'Pre-level' : 'Level $level';
