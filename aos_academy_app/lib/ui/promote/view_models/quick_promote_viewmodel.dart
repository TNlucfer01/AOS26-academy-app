// AOS26: Promote a set of students picked somewhere else (#136): picked rows
// on Students, or those who took a test on its results. Same checks and
// route as the Promote tab.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/command_api_error.dart';
import 'promote_source.dart';

class QuickPromoteViewModel extends ChangeNotifier implements PromoteSource {
  QuickPromoteViewModel({required StudentsRepository studentsRepository, required List<PromoteStudent> students})
      : _students = studentsRepository,
        ticked = [
          for (final s in students)
            if (s.canPromote) s,
        ] {
    promote = Command1<List<Promoted>, String>(_promote);
  }

  final StudentsRepository _students;

  @override
  final List<PromoteStudent> ticked;

  @override
  late final Command1<List<Promoted>, String> promote;

  @override
  Refusal? get refusal => promote.refusal;

  @override
  String? fieldError(String field) => promote.fieldError(field);

  Future<Result<List<Promoted>>> _promote(String reason) async {
    final ids = [for (final s in ticked) s.id];
    if (ids.isEmpty) {
      return const Result.failure(
        ApiException.invalid(field: 'studentIds', message: 'These students are already at the top level.'),
      );
    }
    if (reason.trim().isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'reason', message: 'Say why they are promoted.'));
    }
    return _students.promote(ids, reason: reason.trim());
  }

  @override
  void dispose() {
    promote.dispose();
    super.dispose();
  }
}
