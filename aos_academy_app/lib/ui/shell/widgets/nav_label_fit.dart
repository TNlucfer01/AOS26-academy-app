// AOS26: how the five bottom tab labels fit (UX review, 21 and 27 Dec 2026).
// Every label always shows, on one line: when the longest one doesn't fit its
// fifth of the bar, all labels shrink together until it does (about 10 px on
// a 360 px wide phone). An icon alone doesn't say which tab it is, so they
// never hide, and they never wrap, so the icons stay in one row.

import 'package:material_ui/material_ui.dart';

import '../../core/text_fit.dart';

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
  final widest = widestText(labels, style: style, textScaler: textScaler, textDirection: textDirection);
  if (widest == 0) return 1;
  final room = width / labels.length - navLabelPadding;
  return (room / widest).clamp(0.0, 1.0);
}
