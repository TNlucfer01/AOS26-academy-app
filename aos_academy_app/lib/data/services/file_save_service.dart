// AOS26: saves a PDF (AD-32) or an Excel file (AD-31) on this phone, and opens a
// PDF. SavedFiles.kt does the work. Tests swap it for testing/fakes/services/fake_file_save_service.dart.

import 'dart:typed_data';

import 'package:flutter/services.dart' show MethodChannel;

import '../../domain/models/saved_file.dart';

abstract class FileSaveService {
  /// Saves [bytes] as [name]: in Downloads on Android 10 and newer, and where the
  /// academy chooses on older ones. Null when it went back without choosing.
  /// Throws a PlatformException when the phone can't save it.
  Future<SavedFile?> savePdf(String name, Uint8List bytes);

  /// The same for an Excel file.
  Future<SavedFile?> saveExcel(String name, Uint8List bytes);

  /// Shows a saved PDF in the phone's PDF app. False when it has none.
  Future<bool> openPdf(Uri uri);
}

class AndroidFileSaveService implements FileSaveService {
  static const _channel = MethodChannel('aos26/files');

  @override
  Future<SavedFile?> savePdf(String name, Uint8List bytes) => _save(name, 'application/pdf', bytes);

  @override
  Future<SavedFile?> saveExcel(String name, Uint8List bytes) =>
      _save(name, 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', bytes);

  Future<SavedFile?> _save(String name, String mime, Uint8List bytes) async {
    final saved = await _channel.invokeMapMethod<String, Object?>('save', {'name': name, 'mime': mime, 'bytes': bytes});
    if (saved == null) return null;
    return (uri: Uri.parse(saved['uri']! as String), inDownloads: saved['inDownloads']! as bool);
  }

  @override
  Future<bool> openPdf(Uri uri) async => await _channel.invokeMethod<bool>('openPdf', {'uri': '$uri'}) ?? false;
}
