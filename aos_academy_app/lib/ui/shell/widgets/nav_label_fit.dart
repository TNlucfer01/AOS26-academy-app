// AOS26: how the five bottom tab labels fit (UX review, 21 Dec 2026). Every
// label stays on one line: when the longest one doesn't fit its fifth of the
// bar, all labels shrink together, down to [minNavLabelScale]. Narrower than
// that they hide, and the app bar title still names the tab. The labels never
// wrap, so the icons stay in one row.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The smallest the labels shrink to before they hide: 85 % of their size.
const minNavLabelScale = 0.85;

/// Room each tab keeps on either side of its label, together.
const navLabelPadding = 8.0;

class NavLabelFit {
  const NavLabelFit({required this.show, required this.scale});

  /// Whether the labels show at all.
  final bool show;

  /// How much the labels shrink (1 = their own size).
  final double scale;

  @override
  String toString() => 'NavLabelFit(show: $show, scale: ${scale.toStringAsFixed(2)})';
}

/// How [labels] fit side by side in a bar [width] wide, measured in [style]
/// at the person's own text size ([textScaler]).
NavLabelFit fitNavLabels({
  required double width,
  required List<String> labels,
  required TextStyle style,
  TextScaler textScaler = TextScaler.noScaling,
  TextDirection textDirection = TextDirection.ltr,
}) {
  if (labels.isEmpty) return const NavLabelFit(show: true, scale: 1);
  final room = width / labels.length - navLabelPadding;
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
  if (widest <= room) return const NavLabelFit(show: true, scale: 1);
  final scale = room / widest;
  if (scale >= minNavLabelScale) return NavLabelFit(show: true, scale: scale);
  return const NavLabelFit(show: false, scale: 1);
}
