// AOS26: A-08 Student page (ticket #10). Reloads when the student changes
// (edit, level change, login) through the students repository.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class StudentPageViewModel extends ChangeNotifier {
  StudentPageViewModel({required StudentsRepository studentsRepository, required this.studentId})
      : _students = studentsRepository {
    load = Command0<void>(_load)..execute();
    _students.addListener(_reload);
  }

  final StudentsRepository _students;
  final int studentId;

  late final Command0<void> load;

  StudentPage? _page;
  StudentPage? get page => _page;

  String? get loadError => switch (load.error) {
        final ApiException e => e.message,
        null => null,
        _ => 'Something went wrong. Please try again.',
      };

  void _reload() => load.execute();

  Future<Result<void>> _load() async {
    final result = await _students.getStudent(studentId);
    if (result case Ok(:final value)) {
      _page = value;
      notifyListeners();
    }
    return switch (result) {
      Ok() => const Result.ok(null),
      Failure(:final error) => Result.failure(error),
    };
  }

  @override
  void dispose() {
    _students.removeListener(_reload);
    super.dispose();
  }
}
