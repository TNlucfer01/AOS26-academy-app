// AOS26: "chooses" the file a test puts in [next].

import 'dart:typed_data';

import 'package:aos_academy_app/data/services/file_picker_service.dart';
import 'package:aos_academy_app/domain/models/student_import.dart';

class FakeFilePickerService implements FilePickerService {
  /// The file chosen next; null is going back without one.
  PickedFile? next = (name: 'students.xlsx', bytes: Uint8List.fromList(const [80, 75, 3, 4]));

  @override
  Future<PickedFile?> pickExcel() async => next;
}
