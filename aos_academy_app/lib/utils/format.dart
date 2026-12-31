// AOS26: shared number and duration formatters.

/// 492 seconds as "08:12", or "-" when missing.
String formatDuration(int? seconds) {
  if (seconds == null) return '-';
  return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// Formats whole numbers without ".0" and fractions to one decimal place.
String formatNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

/// One decimal, rounded down, the same as the server's (D-99): 99.97 is 99.9,
/// so nothing under 100 reads as 100.
double floorPercent(num value) => (value * 10 + 1e-6).floorToDouble() / 10;

/// "79.7%", "80%".
String formatPercent(num value) => '${formatNumber(floorPercent(value))}%';
