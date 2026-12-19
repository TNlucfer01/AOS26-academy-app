// AOS26: Change level with a reason (ticket #12), for one student (from the
// student page) or many (press and hold on the Students list). The system
// never promotes on its own (D-6).

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/level.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

typedef LevelChangeRequest = ({int toLevel, String reason});

class ChangeLevelViewModel {
  ChangeLevelViewModel({required StudentsRepository studentsRepository, required this.studentIds, this.currentLevel})
      : _students = studentsRepository {
    save = Command1<int, LevelChangeRequest>(_save);
  }

  final StudentsRepository _students;
  final List<int> studentIds;

  /// The level now, when it's one student.
  final int? currentLevel;

  /// Pre-level and Level 1 to 8.
  List<({int value, String name})> get levels => [for (final l in allLevels) (value: l, name: levelNameOf(l))];

  late final Command1<int, LevelChangeRequest> save;

  ApiException? get error => switch (save.error) {
        final ApiException e => e,
        _ => null,
      };

  String? fieldError(String field) => error?.field == field ? error!.message : null;

  Future<Result<int>> _save(LevelChangeRequest r) async {
    if (r.toLevel < 0) {
      return const Result.failure(ApiException.invalid(field: 'toLevel', message: 'Choose the new level.'));
    }
    if (r.reason.trim().isEmpty) {
      return const Result.failure(ApiException.invalid(field: 'reason', message: 'Say why the level changes.'));
    }
    return _students.changeLevel(studentIds, toLevel: r.toLevel, reason: r.reason.trim());
  }
}
