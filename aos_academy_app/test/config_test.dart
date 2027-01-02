// AOS26: what Android is told about the app (android/app/src/main/AndroidManifest.xml).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the name under the icon is a name, not a code word', () {
    expect(manifest, contains('android:label="Abacus Online Academy"'));
  });

  test('the web page describes the app, not the Flutter template', () {
    for (final file in ['web/index.html', 'web/manifest.json']) {
      expect(File(file).readAsStringSync(), isNot(contains('A new Flutter project')), reason: file);
    }
  });

  test('phone backup is off: a login copied to another phone cannot be read there', () {
    expect(manifest, contains('android:allowBackup="false"'));
  });
}
