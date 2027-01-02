// AOS26: A-11 New assessment (ticket #16), steps 1 to 3: details, students,
// and question counts per level. Step 4 reviews and sends (#17).
// Step rules, credit math, and field-to-step mapping live in [AssessmentDraftForm];
// this view model owns loading and the save/send commands.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/assessments/assessments_repository.dart';
import '../../../data/repositories/groups/groups_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/assessment.dart';
import '../../../domain/models/student.dart';
import '../../../domain/models/student_group.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../../utils/screen_loader.dart';
import '../../core/command_api_error.dart';
import 'assessment_draft_form.dart';

typedef LoadedDraft = ({AssessmentForm form, Assessment? saved});

class NewAssessmentViewModel extends ChangeNotifier {
  NewAssessmentViewModel({
    required AssessmentsRepository assessmentsRepository,
    this._groupsRepository,
    this.assessmentId,
    DateTime Function()? clock,
  })  : _assessments = assessmentsRepository,
        _draft = AssessmentDraftForm(clock: clock) {
    load = ScreenLoader<LoadedDraft>(
      _load,
      onValue: (data) => _draft.applyLoaded(data.form, data.saved),
    );
    saveDraft = Command0<Assessment>(_saveDraft);
    send = Command0<SendResult>(_send);
  }

  final AssessmentsRepository _assessments;
  final GroupsRepository? _groupsRepository;
  final AssessmentDraftForm _draft;

  /// Something was changed since the draft was opened or last saved (#117):
  /// leaving then asks "Leave without saving?" first.
  bool get hasUnsavedChanges => _edits != _savedEdits;

  /// How many edits were made, and how many the last save took along: one
  /// typed while a save is on its way is still unsaved after it.
  int _edits = 0;
  int _savedEdits = 0;

  /// This screen has saved the draft: until the next edit, the server's is the one shown.
  bool _savedHere = false;

  /// Every edit goes through here: what the server said about the draft
  /// before it no longer holds.
  void _edit(void Function() change) {
    change();
    _edits += 1;
    saveDraft.clearResult();
    send.clearResult();
    notifyListeners();
  }

  /// Set when an existing draft is opened.
  int? assessmentId;

  late final ScreenLoader<LoadedDraft> load;
  late final Command0<Assessment> saveDraft;

  /// Saves the draft if it changed, then sends it (#17).
  late final Command0<SendResult> send;

  AssessmentForm? get form => _draft.form;
  String? get loadError => load.errorMessage;

  // ---- Steps ---------------------------------------------------------------

  int get step => _draft.step;
  static const stepCount = AssessmentDraftForm.stepCount;

  /// The draft is on its way to the server: the steps wait for the answer.
  bool get busy => saveDraft.running || send.running;

  void back() {
    if (busy) return;
    _draft.back();
    notifyListeners();
  }

  bool get canGoOn => !busy && _draft.canGoOn();

  /// What is still missing on this step, or null.
  String? get missingWords => _draft.missingWords;
  bool get canSaveDraft => _draft.canSaveDraft;

  void next() {
    if (busy) return;
    _draft.next();
    notifyListeners();
  }

  void goTo(int step) {
    if (busy) return;
    _draft.goTo(step);
    notifyListeners();
  }

  // ---- Step 4: review ------------------------------------------------------

  int get creditsNeeded => _draft.creditsNeeded;
  int get missingCredits => _draft.missingCredits;

  /// Remove students: back to step 2.
  void removeStudents() => goTo(1);

  /// Reads the credits again, after some may have been bought. Edits stay.
  Future<void> refreshCredits() => load.execute();

  /// Non-field refusal from Save draft or Send, ready for RefusalPanel
  /// (short of credits shows inside Review instead).
  Refusal? get refusal =>
      saveDraft.refusalBeside(_hasBox) ??
      (send.apiError?.code == ApiErrorCodes.creditsShort ? null : send.refusalBeside(_hasBox));

  static bool _hasBox(String field) =>
      const {'name', 'timeLimitMinutes', 'endsAt', 'studentIds'}.contains(field) || field.startsWith('countsByLevel.');

  // ---- Step 1: details -----------------------------------------------------

  String get name => _draft.name;
  set name(String value) => _edit(() => _draft.name = value);

  int get timeLimitMinutes => _draft.timeLimitMinutes;
  set timeLimitMinutes(int value) => _edit(() => _draft.timeLimitMinutes = value);

  DateTime get endsAt => _draft.endsAt;
  set endsAt(DateTime value) => _edit(() => _draft.endsAt = value);

  // ---- Step 2: students ----------------------------------------------------

  Set<int> get picked => _draft.picked;
  int? get levelFilter => _draft.levelFilter;
  int? get groupFilter => _draft.groupFilter;
  String get searchQuery => _draft.searchQuery;
  List<LevelChoice> get levelChoices => _draft.levelChoices;

  /// Empty while the academy has no groups (AD-39).
  List<LevelChoice> get groupChoices => _draft.groups?.choices ?? const [];
  List<AssessmentStudent> get students => _draft.students;
  int get creditsLeft => _draft.creditsLeft;

  void search(String text) {
    if (text == _draft.searchQuery) return;
    _draft.searchQuery = text;
    notifyListeners();
  }

  void chooseLevel(int? level) {
    _draft.chooseLevel(level);
    notifyListeners();
  }

  void chooseGroup(int? groupId) {
    _draft.chooseGroup(groupId);
    notifyListeners();
  }

  void toggle(int studentId) => _edit(() => _draft.toggle(studentId));

  void toggleAllShown() => _edit(() => _draft.toggleAllShown());

  // ---- Step 3: counts per level -------------------------------------------

  List<({int level, String levelName, int students})> get levels => _draft.levels;
  List<String> typesOf(int level) => _draft.typesOf(level);
  QuestionCounts countsFor(int level) => _draft.countsFor(level);

  void setCount(int level, String type, int value) => _edit(() => _draft.setCount(level, type, value));

  // ---- Saving --------------------------------------------------------------

  /// The server's words for one field (for example "countsByLevel.2.divide").
  String? fieldError(String field) => saveDraft.fieldError(field) ?? send.fieldError(field);

  AssessmentDraft get draft => _draft.toDraft();

  Future<Result<Assessment>> _saveDraft() async {
    final edits = _edits;
    final result = await _assessments.saveDraft(draft, id: assessmentId);
    if (result case Ok(:final value)) {
      assessmentId = value.id;
      _savedEdits = edits;
      _savedHere = true;
    } else if (result case Failure(error: final ApiException e) when e.field != null) {
      _draft.jumpToErrorField(e.field!);
    }
    return result;
  }

  Future<Result<SendResult>> _send() async {
    // After a lost answer the test may be sent already, and a save of it is
    // refused: with nothing to save, only the send is tried again.
    if (!_savedHere || hasUnsavedChanges) {
      if (await _saveDraft() case Failure(:final error)) return Result.failure(error);
    }
    final result = await _assessments.send(assessmentId!);
    if (result case Failure(error: final ApiException e) when e.code == ApiErrorCodes.creditsShort) {
      _draft.serverCreditsLeft = e.creditsHave;
      notifyListeners();
    } else if (result case Failure(error: final ApiException e) when e.field != null) {
      _draft.jumpToErrorField(e.field!);
      notifyListeners();
    }
    return result;
  }

  Future<Result<LoadedDraft>> _load() async {
    final (form, groups) = await (
      _assessments.getForm(),
      _groupsRepository?.groupsIfAny() ?? Future<GroupList?>.value(),
    ).wait;
    _draft.groups = groups ?? _draft.groups;
    if (form case Failure(:final error)) return Result.failure(error);
    final loadedForm = (form as Ok<AssessmentForm>).value;
    if (assessmentId case final id?) {
      final saved = await _assessments.getAssessment(id);
      return switch (saved) {
        Ok(:final value) => Result.ok((form: loadedForm, saved: value)),
        Failure(:final error) => Result.failure(error),
      };
    }
    return Result.ok((form: loadedForm, saved: null));
  }

  @override
  void dispose() {
    load.dispose();
    saveDraft.dispose();
    send.dispose();
    super.dispose();
  }
}
