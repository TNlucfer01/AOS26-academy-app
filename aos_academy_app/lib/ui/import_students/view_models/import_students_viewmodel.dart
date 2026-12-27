// AOS26: Import from Excel (#199): choose a file, see what the server found in
// it, then add the good rows, with their logins (#200) or saved for later.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../data/services/external_link_service.dart';
import '../../../data/services/file_picker_service.dart';
import '../../../domain/models/student_import.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/command_api_error.dart';
import '../../core/login_sender.dart';

class ImportStudentsViewModel extends ChangeNotifier {
  ImportStudentsViewModel({required StudentsRepository studentsRepository, required this._files, required this._links})
      : _students = studentsRepository,
        sender = LoginSender(students: studentsRepository) {
    check = Command0<ImportCheck>(_check);
    add = Command1<ImportResult, bool>(_add);
  }

  final StudentsRepository _students;
  final FilePickerService _files;
  final ExternalLinkService _links;

  /// Reads the chosen file. Run it again after buying more places.
  late final Command0<ImportCheck> check;

  /// Adds the good rows; true also approves them and sends their logins.
  late final Command1<ImportResult, bool> add;

  /// Sends the logins after [add] with true.
  final LoginSender sender;

  PickedFile? _file;
  String? get fileName => _file?.name;

  /// Which button started the last [add], to show its spinner.
  bool lastWithLogins = false;

  ImportCheck? get found => switch (check.result) {
        Ok(:final value) => value,
        _ => null,
      };

  ImportResult? get added => switch (add.result) {
        Ok(:final value) => value,
        _ => null,
      };

  /// A problem with the file or the connection, to show under the buttons.
  String? get checkError => check.errorMessage;

  /// The server may refuse what it allowed a moment ago (someone else added
  /// students in between).
  Refusal? get addRefusal => switch (add.error) {
        final ApiException e => e.refusal,
        null => null,
        _ => (message: defaultErrorMessage, offers: const []),
      };

  /// Opens the template in the browser, which downloads it. False when
  /// nothing could open it.
  Future<bool> openTemplate() => _links.open(_students.importTemplateUrl);

  /// Going back without a file changes nothing.
  Future<void> chooseFile() async {
    final PickedFile? file;
    try {
      file = await _files.pickExcel();
    } on Exception catch (e) {
      debugPrint('Could not read the chosen file: $e');
      _file = null;
      return check.execute();
    }
    if (file == null) return;
    _file = file;
    add.clearResult();
    await check.execute();
  }

  Future<Result<ImportCheck>> _check() async {
    final file = _file;
    if (file == null) {
      return const Result.failure(
        ApiException.invalid(field: 'file', message: "This file can't be opened. Choose another one."),
      );
    }
    if (file.bytes.length > maxImportBytes) {
      return const Result.failure(
        ApiException.invalid(field: 'file', message: 'Choose a file smaller than 1 MB.'),
      );
    }
    return _students.checkImport(file.bytes);
  }

  Future<Result<ImportResult>> _add(bool withLogins) async {
    lastWithLogins = withLogins;
    final result = await _students.importStudents(_file!.bytes);
    if (result case Ok(:final value) when withLogins && value.added.isNotEmpty) {
      // Not awaited: the screen shows its progress.
      sender.start(value.added);
    }
    return result;
  }

  @override
  void dispose() {
    check.dispose();
    add.dispose();
    sender.dispose();
    super.dispose();
  }
}
