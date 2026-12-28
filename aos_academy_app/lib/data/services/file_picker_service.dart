// AOS26: lets the academy choose an Excel file on this phone (#199). Tests swap
// it for testing/fakes/services/fake_file_picker_service.dart.

import 'package:file_selector/file_selector.dart';

import '../../domain/models/student_import.dart';

abstract class FilePickerService {
  /// The chosen .xlsx file, or null when the academy went back without one.
  Future<PickedFile?> pickExcel();
}

class SystemFilePickerService implements FilePickerService {
  static const _excel = XTypeGroup(
    label: 'Excel',
    extensions: ['xlsx'],
    mimeTypes: ['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'],
    uniformTypeIdentifiers: ['org.openxmlformats.spreadsheetml.sheet'],
  );

  @override
  Future<PickedFile?> pickExcel() async {
    final file = await openFile(acceptedTypeGroups: const [_excel]);
    return file == null ? null : (name: file.name, bytes: await file.readAsBytes());
  }
}
