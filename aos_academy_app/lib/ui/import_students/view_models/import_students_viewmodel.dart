// AOS26: Import from Excel (#199): choose a file, see what the server found in
// it, then add the good rows, with their logins (#200) or saved for later.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../data/services/api/api_exception.dart';
import '../../../data/services/file_picker_service.dart';
import '../../../data/services/file_save_service.dart';
import '../../../domain/models/saved_file.dart';
import '../../../domain/models/student_import.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/command_api_error.dart';
import '../../core/login_sender.dart';

class ImportStudentsViewModel extends ChangeNotifier {
  ImportStudentsViewModel({required StudentsRepository studentsRepository, required this._files, required this._saver})
      : _students = studentsRepository,
        sender = LoginSender(students: studentsRepository) {
    saveTemplate = Command0<SavedFile?>(_saveTemplate);
    check = Command0<ImportCheck>(_check);
    add = Command1<ImportResult, bool>(_add);
  }

  final StudentsRepository _students;
  final FilePickerService _files;
  final FileSaveService _saver;

  /// Saves the template on this phone, without leaving the app. Null when the
  /// academy went back without choosing a place.
  late final Command0<SavedFile?> saveTemplate;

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

  Future<Result<SavedFile?>> _saveTemplate() async {
    switch (await _students.getImportTemplate()) {
      case Failure(:final error):
        return Result.failure(error);
      case Ok(value: null):
        return const Result.failure(
          ApiException(status: 0, code: 'TEMPLATE_NOT_DOWNLOADED', message: "The sample file didn't download. Please try again."),
        );
      case Ok(:final value?):
        try {
          return Result.ok(await _saver.saveExcel('student-import-template.xlsx', value));
        } on Exception catch (e) {
          debugPrint('The sample file was not saved: $e');
          return const Result.failure(
            ApiException(
              status: 0,
              code: 'TEMPLATE_NOT_SAVED',
              message: "The sample file couldn't be saved. Check that this phone has free space and try again.",
            ),
          );
        }
    }
  }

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
    saveTemplate.dispose();
    check.dispose();
    add.dispose();
    sender.dispose();
    super.dispose();
  }
}
