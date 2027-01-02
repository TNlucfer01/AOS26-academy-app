// AOS26: shared number and duration formatters.

import 'dates.dart';

/// 492 seconds as "8:12", or "-" when missing.
String formatDuration(int? seconds) => seconds == null ? '-' : formatMinutesSeconds(seconds);

/// Formats whole numbers without ".0" and fractions to one decimal place.
String formatNumber(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(1);

/// One decimal, rounded down, the same as the server's (D-99): 99.97 is 99.9,
/// so nothing under 100 reads as 100.
double floorPercent(num value) => (value * 10 + 1e-6).floorToDouble() / 10;

/// "79.7%", "80%".
String formatPercent(num value) => '${formatNumber(floorPercent(value))}%';

/// An Indian number as "91000 00060", with or without +91 in [value]. Anything
/// else, such as an email, comes back unchanged. Only for showing: calls,
/// WhatsApp, search and saving use the plain digits.
String formatPhone(String value) {
  final digits = RegExp(r'^(?:\+?91)?([1-9]\d{4})(\d{5})$').firstMatch(value.replaceAll(' ', ''));
  return digits == null ? value : '${digits[1]} ${digits[2]}';
}
