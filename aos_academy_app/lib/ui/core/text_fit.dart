// AOS26: how wide words are on this phone, so a layout can stack or shrink
// before anything is cut (AD-42: words wrap, never cut).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The width of the widest of [texts], each on one line in [style].
double widestText(
  Iterable<String> texts, {
  required TextStyle style,
  TextScaler textScaler = TextScaler.noScaling,
  TextDirection textDirection = TextDirection.ltr,
}) {
  var widest = 0.0;
  for (final text in texts) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  return widest;
}

/// [widestText] as a Text in [context] draws it: the phone's text size and
/// bold setting, and the style around it.
double widestTextIn(BuildContext context, Iterable<String> texts, TextStyle style) {
  final drawn = DefaultTextStyle.of(context).style.merge(style);
  return widestText(
    texts,
    style: MediaQuery.boldTextOf(context) ? drawn.copyWith(fontWeight: FontWeight.bold) : drawn,
    textScaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
  );
}

/// The widest single word of [text], which can't wrap.
double widestWordIn(BuildContext context, String text, TextStyle style) =>
    widestTextIn(context, text.split(RegExp(r'\s+')), style);
