// AOS26: what Android is told about the app (android/app/src/main/AndroidManifest.xml).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

  test('the name under the icon is a name, not a code word', () {
    expect(manifest, contains('android:label="Abacus Online Academy"'));
  });

  test('phone backup is off: a login copied to another phone cannot be read there', () {
    expect(manifest, contains('android:allowBackup="false"'));
  });
}
