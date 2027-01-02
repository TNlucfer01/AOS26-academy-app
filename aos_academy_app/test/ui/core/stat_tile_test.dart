// AOS26: a long number on a narrow tile shrinks instead of being cut, which
// would read as another number (UX check, 27 Dec 2026).

import 'package:aos_academy_app/ui/core/ui/stat_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the whole number shows inside a narrow tile', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(child: SizedBox(width: 76, child: StatTile(value: '41.8/50', label: 'Average'))),
      ),
    ));
    final tile = tester.getRect(find.byType(StatTile));
    final number = tester.getRect(find.text('41.8/50'));
    expect(number.left, greaterThanOrEqualTo(tile.left));
    expect(number.right, lessThanOrEqualTo(tile.right));
    expect(tester.widget<Text>(find.text('41.8/50')).overflow, isNull, reason: 'never cut with dots');
  });
}
