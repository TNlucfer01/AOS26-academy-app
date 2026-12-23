// AOS26: who Promote offers from the Students list.

import 'package:aos_academy_app/domain/models/promotion_candidate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only an active student below Level 8 can be promoted', () {
    bool can({required int level, bool active = true}) =>
        promotionCandidate(id: 1, name: 'Asha', level: level, active: active).canPromote;

    expect(can(level: 7), isTrue);
    expect(can(level: 8), isFalse);
    expect(can(level: 2, active: false), isFalse);
  });
}
