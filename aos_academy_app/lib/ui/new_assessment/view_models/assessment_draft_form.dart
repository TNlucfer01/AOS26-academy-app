// AOS26: plain form model for New assessment (#16, #17): owns step rules,
// credit math, question counts, and server field-to-step routing.

import '../../../domain/models/assessment.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/dates.dart';
import '../../core/student_picker.dart';

class AssessmentDraftForm {
  AssessmentDraftForm({DateTime Function()? clock}) {
    // Tomorrow at 8 pm, India time, until the academy picks another.
    final tomorrow = toIst((clock ?? DateTime.now)()).add(const Duration(days: 1));
    endsAt = fromIst(tomorrow, 20, 0);
  }

  static const stepCount = 4;

  AssessmentForm? form;

  /// The academy's groups (AD-39), or null when they didn't load.
  GroupList? groups;
  int? serverCreditsLeft;

  int _step = 0;
  int get step => _step;

  String name = '';
  int? _timeLimit;
  int get timeLimitMinutes => _timeLimit ?? form?.defaultTimeLimitMinutes ?? 10;
  set timeLimitMinutes(int value) => _timeLimit = value;

  late DateTime endsAt;

  late final _picker = StudentPicker<AssessmentStudent>(
    all: () => form?.students ?? const [],
    idOf: (s) => s.id,
    nameOf: (s) => s.name,
    rollNoOf: (s) => s.rollNo,
    levelOf: (s) => s.level,
    groupOf: (s) => groups?.groupIdOf(s.id),
    query: () => searchQuery,
  );
  Set<int> get picked => _picker.ids;

  int? get levelFilter => _picker.level;
  int? get groupFilter => _picker.group;

  String searchQuery = '';

  final Map<int, QuestionCounts> _counts = {};

  List<LevelChoice> get levelChoices => form?.levelChoices ?? const [];

  int get creditsLeft => serverCreditsLeft ?? form?.creditsLeft ?? 0;

  /// Credits needed for Send: one per student.
  int get creditsNeeded => picked.length;

  /// How many credits are missing, 0 when there are enough.
  int get missingCredits => (creditsNeeded - creditsLeft).clamp(0, creditsNeeded);

  bool canGoOn() => switch (_step) {
        0 => name.trim().isNotEmpty && timeLimitMinutes > 0,
        1 => picked.isNotEmpty,
        2 => levels.every((l) => countsFor(l.level).total > 0),
        _ => missingCredits == 0,
      };

  /// Why this step can't go on, or null. The time limit's box and the review
  /// say their own.
  String? get missingWords => switch (_step) {
        0 when name.trim().isEmpty => 'Give the test a name to go on.',
        1 when picked.isEmpty => 'Select at least one student to go on.',
        2 => switch (levels.where((l) => countsFor(l.level).total == 0).firstOrNull) {
            null => null,
            final empty => '${empty.levelName} needs at least one question.',
          },
        _ => null,
      };

  /// The review can always be saved: short of credits only stops Send.
  bool get canSaveDraft => _step == stepCount - 1 || canGoOn();

  static int stepOf(String field) =>
      field.startsWith('countsByLevel') ? 2 : (field == 'studentIds' ? 1 : 0);

  void jumpToErrorField(String field) {
    _step = stepOf(field);
  }

  void back() {
    if (_step > 0) _step--;
  }

  void next() {
    if (!canGoOn() || _step >= stepCount - 1) return;
    _step++;
  }

  void goTo(int step) {
    _step = step.clamp(0, stepCount - 1);
  }

  void chooseLevel(int? level) => _picker.chooseLevel(level);

  void chooseGroup(int? groupId) => _picker.chooseGroup(groupId);

  List<AssessmentStudent> get students => _picker.shown;

  void toggle(int studentId) => _picker.toggle(studentId);

  /// Picks (or drops, when all are picked) every student under the chip.
  void toggleAllShown() => _picker.toggleAllShown();

  /// The levels of the picked students, with how many students each.
  List<({int level, String levelName, int students})> get levels {
    final byLevel = <int, int>{};
    for (final s in _picker.picked) {
      byLevel[s.level] = (byLevel[s.level] ?? 0) + 1;
    }
    final keys = byLevel.keys.toList()..sort();
    return [
      for (final l in keys)
        (level: l, levelName: form?.mixOf(l)?.levelName ?? levelNameOf(l), students: byLevel[l]!),
    ];
  }

  /// The types a level offers; the others have no box.
  List<String> typesOf(int level) => form?.mixOf(level)?.types ?? const [QuestionTypes.addSub];

  /// The counts for a level: what the academy typed, or the usual mix.
  QuestionCounts countsFor(int level) => _counts[level] ?? form?.mixOf(level)?.usualMix ?? const QuestionCounts();

  void setCount(int level, String type, int value) {
    final c = countsFor(level);
    _counts[level] = switch (type) {
      QuestionTypes.multiply => c.copyWith(multiply: value),
      QuestionTypes.divide => c.copyWith(divide: value),
      _ => c.copyWith(addSub: value),
    };
  }

  AssessmentDraft toDraft() => AssessmentDraft(
        name: name.trim(),
        timeLimitMinutes: timeLimitMinutes,
        endsAt: endsAt,
        studentIds: picked.toList()..sort(),
        countsByLevel: {for (final l in levels) l.level: countsFor(l.level)},
      );

  /// Later loads only bring the credits and students up to date: the saved
  /// draft fills the form once, so the academy's edits stay.
  void applyLoaded(AssessmentForm loadedForm, Assessment? saved) {
    final firstLoad = form == null;
    form = loadedForm;
    serverCreditsLeft = null;
    if (saved != null && firstLoad) {
      name = saved.name;
      _timeLimit = saved.timeLimitMinutes;
      if (saved.endsAt != null) endsAt = saved.endsAt!;
      _picker.replace(saved.students.map((s) => s.id));
      _counts
        ..clear()
        ..addAll(saved.countsByLevel);
    } else if (saved == null && firstLoad) {
      _startReady(loadedForm);
    }
  }

  /// A new test starts ready to send (AD-40): the server's name, everyone
  /// picked, and the review open, or the first step that still needs something.
  void _startReady(AssessmentForm loadedForm) {
    final suggested = loadedForm.suggestedName;
    if (suggested == null || loadedForm.students.isEmpty) return;
    name = suggested;
    _picker.replace(loadedForm.students.map((s) => s.id));
    while (_step < stepCount - 1 && canGoOn()) {
      _step++;
    }
  }
}
