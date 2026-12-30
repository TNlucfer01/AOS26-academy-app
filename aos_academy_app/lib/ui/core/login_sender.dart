// AOS26: approves many students and sends their logins, a few in each call
// (#200), for Import from Excel and Approve all. When a call fails or the
// screen closes, the students not reached yet stay Waiting approval.

import 'package:flutter/foundation.dart';

import '../../data/repositories/students/students_repository.dart';
import '../../domain/models/student.dart';
import '../../domain/models/student_import.dart';
import '../../utils/result.dart';
import 'command_api_error.dart';

class LoginSender extends ChangeNotifier {
  LoginSender({required this._students});

  final StudentsRepository _students;

  List<Student> _all = const [];
  final List<({Student student, ApprovedStudent result})> _done = [];
  bool _running = false;
  bool _closed = false;
  Refusal? _stopped;

  bool get running => _running;
  int get total => _all.length;
  int get done => _done.length;
  bool get finished => !_running && done == total;

  /// Why sending stopped before the end, with the ways out, or null.
  Refusal? get stopped => _stopped;

  int get approved => _done.where((d) => d.result.approved).length;

  /// Approved, but the login did not go on any channel (AD-35), and why.
  List<({Student student, String words})> get notSent => [
        for (final (:student, :result) in _done)
          if (result.sentTo.isNotEmpty && result.sentTo.every((sent) => sent.notSent))
            (student: student, words: [for (final sent in result.sentTo) sent.words].join('\n')),
      ];

  /// Refused by the server, with its reason.
  List<({Student student, String words})> get refused => [
        for (final d in _done)
          if (!d.result.approved) (student: d.student, words: d.result.message ?? ''),
      ];

  Future<void> start(List<Student> students) {
    _all = List.unmodifiable(students);
    _done.clear();
    return resume();
  }

  /// Goes on with the students not reached yet.
  Future<void> resume() async {
    if (_running) return;
    _running = true;
    _stopped = null;
    notifyListeners();
    final before = done;
    while (done < total && !_closed && _stopped == null) {
      final batch = _all.skip(done).take(StudentsRepository.approveAtOnce).toList();
      switch (await _students.approveStudents([for (final s in batch) s.id])) {
        case Ok(:final value):
          _take(batch, value);
        case Failure(:final error):
          _stopped = (message: messageOf(error), offers: const []);
      }
      if (!_closed) notifyListeners();
    }
    _running = false;
    if (done > before) _students.approvedMany();
    if (!_closed) notifyListeners();
  }

  void _take(List<Student> batch, List<ApprovedStudent> results) {
    // An ended plan refuses everyone: stop there, with Renew, and count nobody.
    final wayOut = results.where((r) => r.offers.isNotEmpty).firstOrNull;
    final byId = {for (final r in results) r.id: r};
    for (final student in batch) {
      final result = byId[student.id];
      if (wayOut != null && !(result?.approved ?? false)) break;
      _done.add((student: student, result: result ?? ApprovedStudent(id: student.id, approved: false)));
    }
    if (wayOut != null) _stopped = (message: wayOut.message ?? '', offers: wayOut.offers);
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
