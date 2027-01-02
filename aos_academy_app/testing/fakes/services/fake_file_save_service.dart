// AOS26: keeps the files the app "saved" on the phone.

import 'dart:typed_data';

import 'package:aos_academy_app/data/services/file_save_service.dart';
import 'package:aos_academy_app/domain/models/saved_file.dart';

class FakeFileSaveService implements FileSaveService {
  /// Every saved file: its name and bytes.
  final Map<String, Uint8List> saved = {};

  /// Every file opened, in order.
  final List<Uri> opened = [];

  /// Set to a PlatformException for a phone that can't save, such as a full one.
  Exception? failure;

  /// Set false for Android 9 and older, where the academy chooses the place.
  bool inDownloads = true;

  /// Set true for going back without choosing a place.
  bool goesBack = false;

  /// Set false for a phone with no PDF app.
  bool opens = true;

  @override
  Future<SavedFile?> savePdf(String name, Uint8List bytes) async {
    if (failure case final e?) throw e;
    if (goesBack) return null;
    saved[name] = bytes;
    return (uri: Uri.parse('content://saved/$name'), inDownloads: inDownloads);
  }

  @override
  Future<SavedFile?> saveExcel(String name, Uint8List bytes) => savePdf(name, bytes);

  @override
  Future<bool> openPdf(Uri uri) async {
    opened.add(uri);
    return opens;
  }
}
