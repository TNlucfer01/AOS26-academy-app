// AOS26: A-11 New assessment (ticket #16), steps 1 to 3: details (name, one
// time limit for everyone, default 10 minutes, end date and time), students
// (level chips, credits left shown) and question counts per level,
// prefilled from the level's usual mix, with types a level doesn't have
// hidden (AD-10, AD-11). Save as draft. Step 4 reviews and sends (#17):
// Send is off while credits left are fewer than the students picked.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/assessment.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';
import '../../../utils/dates.dart';
import '../../../utils/result.dart';

class NewAssessmentViewModel extends ChangeNotifier {
  NewAssessmentViewModel({
    required AssessmentsRepository assessmentsRepository,
    this.assessmentId,
    DateTime Function()? clock,
  })  : _assessments = assessmentsRepository,
        _clock = clock ?? DateTime.now {
    load = Command0<void>(_load)..execute();
    saveDraft = Command0<Assessment>(_saveDraft);
    send = Command0<SendResult>(_send);
    // Tomorrow at 8 pm, India time, until the academy picks another.
    final tomorrow = toIst(_clock()).add(const Duration(days: 1));
    _endsAt = fromIst(tomorrow, 20, 0);
  }

  final AssessmentsRepository _assessments;
  final DateTime Function() _clock;

  /// Set when an existing draft is opened.
  int? assessmentId;

  late final Command0<void> load;
  late final Command0<Assessment> saveDraft;

  /// Saves the draft as it stands, then sends it (#17).
  late final Command0<SendResult> send;

  AssessmentForm? _form;
  AssessmentForm? get form => _form;

  String? get loadError => load.errorMessage;

  // ---- Steps ---------------------------------------------------------------

  /// 0 details, 1 students, 2 questions, 3 review and Send.
  int _step = 0;
  int get step => _step;
  static const stepCount = 4;

  void back() {
    if (_step > 0) {
      _step--;
      notifyListeners();
    }
  }

  bool get canGoOn => switch (_step) {
        0 => _name.trim().isNotEmpty,
        1 => _picked.isNotEmpty,
        2 => levels.every((l) => countsFor(l.level).total > 0),
        _ => missingCredits == 0 && !send.running,
      };

  // ---- Step 4: review ------------------------------------------------------

  /// Credits needed for Send: one per student.
  int get creditsNeeded => _picked.length;

  /// How many credits are missing, 0 when there are enough.
  int get missingCredits => (creditsNeeded - creditsLeft).clamp(0, creditsNeeded);

  /// Remove students: back to step 2.
  void removeStudents() => goTo(1);

  ApiException? get sendError => send.apiError;

  /// Send refusals shown in the footer (short-of-credits renders inside Review).
  ApiException? get visibleSendError => sendError?.code == ApiErrorCodes.creditsShort ? null : sendError;

  /// Non-field refusal from Save draft or Send, ready for RefusalPanel.
  ({String message, List<String> offers})? get refusal {
    final e = saveError ?? visibleSendError;
    return e != null && e.field == null ? (message: e.message, offers: e.offers) : null;
  }

  Future<Result<SendResult>> _send() async {
    final saved = await _saveDraft();
    switch (saved) {
      case Ok(:final value):
        final result = await _assessments.send(value.id);
        // The server counted differently (credits spent elsewhere meanwhile):
        // go by its numbers.
        if (result case Failure(error: final ApiException e) when e.code == ApiErrorCodes.creditsShort) {
          _serverCreditsLeft = e.creditsHave;
          notifyListeners();
        } else if (result case Failure(error: final ApiException e) when e.field != null) {
          // For example a level's bank ran short: show the step with the field.
          _step = _stepOf(e.field!);
          notifyListeners();
        }
        return result;
      case Failure(:final error):
        return Result.failure(error);
    }
  }

  int? _serverCreditsLeft;

  static int _stepOf(String field) =>
      field.startsWith('countsByLevel') ? 2 : (field == 'studentIds' ? 1 : 0);

  void next() {
    if (!canGoOn || _step >= stepCount - 1) return;
    _step++;
    notifyListeners();
  }

  void goTo(int step) {
    _step = step.clamp(0, stepCount - 1);
    notifyListeners();
  }

  // ---- Step 1: details -----------------------------------------------------

  String _name = '';
  String get name => _name;
  set name(String value) {
    _name = value;
    notifyListeners();
  }

  int? _timeLimit;
  int get timeLimitMinutes => _timeLimit ?? _form?.defaultTimeLimitMinutes ?? 10;
  set timeLimitMinutes(int value) {
    _timeLimit = value;
    notifyListeners();
  }

  late DateTime _endsAt;
  DateTime get endsAt => _endsAt;
  set endsAt(DateTime value) {
    _endsAt = value;
    notifyListeners();
  }

  // ---- Step 2: students ----------------------------------------------------

  final Set<int> _picked = {};
  Set<int> get picked => Set.unmodifiable(_picked);

  int? _levelFilter;
  int? get levelFilter => _levelFilter;

  List<LevelChoice> get levelChoices => _form?.levelChoices ?? const [];

  void chooseLevel(int level) {
    _levelFilter = _levelFilter == level ? null : level;
    notifyListeners();
  }

  List<AssessmentStudent> get students => [
        for (final s in _form?.students ?? const <AssessmentStudent>[])
          if (_levelFilter == null || s.level == _levelFilter) s,
      ];

  int get creditsLeft => _serverCreditsLeft ?? _form?.creditsLeft ?? 0;

  void toggle(int studentId) {
    if (!_picked.remove(studentId)) _picked.add(studentId);
    notifyListeners();
  }

  /// Picks (or drops, when all are picked) every student under the chip.
  void toggleAllShown() {
    final shown = students.map((s) => s.id).toSet();
    if (shown.every(_picked.contains)) {
      _picked.removeAll(shown);
    } else {
      _picked.addAll(shown);
    }
    notifyListeners();
  }

  // ---- Step 3: counts per level -------------------------------------------

  /// The levels of the picked students, with how many students each.
  List<({int level, String levelName, int students})> get levels {
    final byLevel = <int, int>{};
    for (final s in _form?.students ?? const <AssessmentStudent>[]) {
      if (_picked.contains(s.id)) byLevel[s.level] = (byLevel[s.level] ?? 0) + 1;
    }
    final keys = byLevel.keys.toList()..sort();
    return [
      for (final l in keys)
        (level: l, levelName: _form?.mixOf(l)?.levelName ?? (l == 0 ? 'Pre-level' : 'Level $l'), students: byLevel[l]!),
    ];
  }

  final Map<int, QuestionCounts> _counts = {};

  /// The types a level offers; the others have no box.
  List<String> typesOf(int level) => _form?.mixOf(level)?.types ?? const [QuestionTypes.addSub];

  /// The counts for a level: what the academy typed, or the usual mix.
  QuestionCounts countsFor(int level) => _counts[level] ?? _form?.mixOf(level)?.usualMix ?? const QuestionCounts();

  void setCount(int level, String type, int value) {
    final c = countsFor(level);
    _counts[level] = switch (type) {
      QuestionTypes.multiply => c.copyWith(multiply: value),
      QuestionTypes.divide => c.copyWith(divide: value),
      _ => c.copyWith(addSub: value),
    };
    saveDraft.clearResult();
    notifyListeners();
  }

  // ---- Saving --------------------------------------------------------------

  ApiException? get saveError => saveDraft.apiError;

  /// The server's words for one field (for example "countsByLevel.2.divide").
  String? fieldError(String field) => saveDraft.fieldError(field) ?? send.fieldError(field);

  AssessmentDraft get draft => AssessmentDraft(
        name: _name.trim(),
        timeLimitMinutes: timeLimitMinutes,
        endsAt: _endsAt,
        studentIds: _picked.toList()..sort(),
        countsByLevel: {for (final l in levels) l.level: countsFor(l.level)},
      );

  Future<Result<Assessment>> _saveDraft() async {
    final result = await _assessments.saveDraft(draft, id: assessmentId);
    if (result case Ok(:final value)) {
      assessmentId = value.id;
    } else if (result case Failure(error: final ApiException e) when e.field != null) {
      // Show the step the field is on.
      final field = e.field!;
      _step = _stepOf(field);
    }
    return result;
  }

  Future<Result<void>> _load() async {
    final form = await _assessments.getForm();
    if (form case Failure(:final error)) return Result.failure(error);
    _form = (form as Ok<AssessmentForm>).value;
    if (assessmentId case final id?) {
      final saved = await _assessments.getAssessment(id);
      switch (saved) {
        case Ok(:final value):
          _name = value.name;
          _timeLimit = value.timeLimitMinutes;
          if (value.endsAt != null) _endsAt = value.endsAt!;
          _picked
            ..clear()
            ..addAll(value.students.map((s) => s.id));
          _counts
            ..clear()
            ..addAll(value.countsByLevel);
        case Failure(:final error):
          return Result.failure(error);
      }
    }
    notifyListeners();
    return const Result.ok(null);
  }
}
