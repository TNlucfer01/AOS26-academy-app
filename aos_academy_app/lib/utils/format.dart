// AOS26: shared number and duration formatters.

/// 492 seconds as "08:12", or "-" when missing.
String formatDuration(int? seconds) {
  if (seconds == null) return '-';
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Formats whole numbers without ".0" and fractions to one decimal place.
String formatNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);
