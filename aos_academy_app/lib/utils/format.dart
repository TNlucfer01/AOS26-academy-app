// AOS26: shared number and duration formatters.

import 'dates.dart';

/// 492 seconds as "8:12", or "-" when missing.
String formatDuration(int? seconds) => seconds == null ? '-' : formatMinutesSeconds(seconds);

/// Formats whole numbers without ".0" and fractions to one decimal place.
String formatNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
