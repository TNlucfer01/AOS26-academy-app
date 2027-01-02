// AOS26: the app's own font for tests that check what fits: the test font is
// far wider, so it can't tell.

import 'package:flutter/services.dart';

Future<void> loadInter() async {
  final inter = FontLoader('Inter');
  for (final weight in [400, 500, 600, 700]) {
    inter.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
  }
  await inter.load();
}
