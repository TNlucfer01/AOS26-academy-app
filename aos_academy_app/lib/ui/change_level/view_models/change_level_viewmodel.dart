// AOS26: Change level with a reason (ticket #12), for one student (from the
// student page) or many (press and hold on the Students list). The system
// never promotes on its own (D-6).

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/student.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';
import '../../../utils/result.dart';

typedef LevelChangeRequest = ({int toLevel, String reason});

class ChangeLevelViewModel extends ChangeNotifier {
  ChangeLevelViewModel({required StudentsRepository studentsRepository, required this.students})
      : _students = studentsRepository {
    save = Command1<int, LevelChangeRequest>(_save);
  }

  final StudentsRepository _students;

  /// The students to change, on their levels before the change.
  final List<Student> students;

  /// The level now, when it's one student.
  int? get currentLevel => students.length == 1 ? students.single.level : null;

  /// Pre-level and Level 1 to 8.
  List<({int value, String name})> get levels => [for (final l in allLevels) (value: l, name: levelNameOf(l))];

  late final Command1<int, LevelChangeRequest> save;

  ApiException? get error => save.apiError;

  Refusal? get refusal => save.refusalBeside(const {'toLevel', 'reason'}.contains);

  String? fieldError(String field) => save.fieldError(field);

  Future<Result<int>> _save(LevelChangeRequest r) async {
    if (r.toLevel < 0) {
      return const Result.failure(ApiException.invalid(field: 'toLevel', message: 'Choose the new level.'));
    }
    if (r.reason.trim().isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'reason', message: 'Say why the level changes.'));
    }
    final ids = [for (final s in students) s.id]..sort();
    return _students.changeLevel(ids, toLevel: r.toLevel, reason: r.reason.trim());
  }

  @override
  void dispose() {
    save.dispose();
    super.dispose();
  }
}
