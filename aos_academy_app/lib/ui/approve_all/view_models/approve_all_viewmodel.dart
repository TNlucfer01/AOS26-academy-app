// AOS26: Approve all (#200): every student Waiting approval, approved together
// with their logins sent.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/student.dart';
import '../../../utils/screen_loader.dart';
import '../../core/login_sender.dart';

class ApproveAllViewModel extends ChangeNotifier {
  ApproveAllViewModel({required StudentsRepository studentsRepository})
      : sender = LoginSender(students: studentsRepository) {
    load = ScreenLoader<StudentList>(
      () => studentsRepository.getStudents(StudentFilter(status: StudentStatus.waitingApproval.wire)),
    );
  }

  late final ScreenLoader<StudentList> load;
  final LoginSender sender;

  List<Student> get waiting => load.value?.students ?? const [];

  bool _started = false;

  /// The academy said yes: the screen shows the progress from now on.
  bool get started => _started;

  void approveAll() {
    if (_started) return;
    _started = true;
    notifyListeners();
    // Not awaited: the screen shows its progress.
    sender.start(waiting);
  }

  @override
  void dispose() {
    load.dispose();
    sender.dispose();
    super.dispose();
  }
}
