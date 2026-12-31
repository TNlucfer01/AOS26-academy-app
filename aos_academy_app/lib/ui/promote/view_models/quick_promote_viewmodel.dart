// AOS26: the Promote sheet's students and reason (#21, #136), picked on the
// Promote tab or on Students. It promotes the students exactly as the sheet
// shows them, even when the list behind it has reloaded.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/command_api_error.dart';

class QuickPromoteViewModel extends ChangeNotifier {
  QuickPromoteViewModel({
    required StudentsRepository studentsRepository,
    required List<PromoteStudent> students,
    required this.onPromoted,
  })
      : _students = studentsRepository,
        ticked = [
          for (final s in students)
            if (s.canPromote) s,
        ] {
    promote = Command1<List<Promoted>, String>(_promote);
  }

  final StudentsRepository _students;

  /// Called once they have moved up, even when the sheet was closed meanwhile:
  /// ticks left behind would promote the same students twice.
  final VoidCallback onPromoted;

  /// The students to promote, on the level each was picked on.
  final List<PromoteStudent> ticked;

  /// Promotes [ticked] with a reason.
  late final Command1<List<Promoted>, String> promote;

  Refusal? get refusal => promote.refusalBeside(const {'studentIds', 'reason'}.contains);

  String? fieldError(String field) => promote.fieldError(field);

  Future<Result<List<Promoted>>> _promote(String reason) async {
    if (ticked.isEmpty) {
      return const Result.failure(
        ApiException.invalid(field: 'studentIds', message: 'None of these students can be promoted.'),
      );
    }
    if (reason.trim().isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'reason', message: 'Say why they are promoted.'));
    }
    final result = await _students.promote(ticked, reason: reason.trim());
    if (result is Ok<List<Promoted>>) onPromoted();
    return result;
  }

  @override
  void dispose() {
    promote.dispose();
    super.dispose();
  }
}
