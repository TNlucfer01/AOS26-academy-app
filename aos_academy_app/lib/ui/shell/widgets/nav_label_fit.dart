// AOS26: how the five bottom tab labels fit (UX review, 21 and 27 Dec 2026).
// Every label always shows, on one line: when the longest one doesn't fit its
// fifth of the bar, all labels shrink together until it does (about 10 px on
// a 360 px wide phone). An icon alone doesn't say which tab it is, so they
// never hide, and they never wrap, so the icons stay in one row.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Room each tab keeps on either side of its label, together.
const navLabelPadding = 4.0;

/// How much [labels] shrink to sit side by side in a bar [width] wide (1 =
/// their own size), measured in [style] at the person's own text size
/// ([textScaler]).
double navLabelScale({
  required double width,
  required List<String> labels,
  required TextStyle style,
  TextScaler textScaler = TextScaler.noScaling,
  TextDirection textDirection = TextDirection.ltr,
}) {
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  if (widest == 0) return 1;
  final room = width / labels.length - navLabelPadding;
  return (room / widest).clamp(0.0, 1.0);
}
