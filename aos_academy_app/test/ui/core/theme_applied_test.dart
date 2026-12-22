// AOS26: every screen uses the shared Bright Markitech components, not its
// own cards, tiles or colours, so the look stays the same everywhere and a
// change to the theme reaches every page.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every widget file outside lib/ui/core.
List<File> screenFiles() => [
      for (final f in Directory('lib/ui').listSync(recursive: true).whereType<File>())
        if (f.path.endsWith('.dart') && !f.path.replaceAll(r'\', '/').contains('lib/ui/core/')) f,
    ];

void main() {
  test('screens use AppCard, never a bare Card', () {
    final offenders = [
      for (final f in screenFiles())
        if (RegExp(r'(?<![A-Za-z_])Card\(').hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('screens use colour roles, never a raw colour', () {
    final offenders = [
      for (final f in screenFiles())
        if (RegExp(r'Color\(0x|(?<![A-Za-z])Colors\.(?!transparent)[a-z]').hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('screens use SectionTitle and StatTile, not their own copies', () {
    final offenders = [
      for (final f in screenFiles())
        if (RegExp(r'class _(SectionTitle|Title|SummaryTile)\b').hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('screens take text sizes from the theme, never a raw font size', () {
    final offenders = [
      for (final f in screenFiles())
        if (RegExp(r'fontSize:\s*\d').hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('choosing several things is always "selected", never picked or ticked', () {
    final offenders = <String>[];
    for (final f in screenFiles()) {
      for (final line in f.readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        if (RegExp(r"'[^']*\s(picked|ticked)\b[^']*'").hasMatch(line)) offenders.add('${f.path}: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty);
  });
}
