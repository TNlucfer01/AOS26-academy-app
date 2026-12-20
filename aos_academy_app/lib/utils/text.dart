// AOS26: small text helpers for UI labels and messages.

/// Returns `"1 <singular>"` or `"$count <plural>"` (defaulting to `<singular>s`).
String plural(int count, String singular, [String? pluralForm]) =>
    '$count ${count == 1 ? singular : (pluralForm ?? '${singular}s')}';

/// Case-insensitive substring match against [text] (empty [query] matches all).
bool matchesNameQuery(String text, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  return text.toLowerCase().contains(needle);
}

/// Matches a student (or registration) by name or roll number.
bool matchesStudentQuery(String name, String? rollNo, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  if (name.toLowerCase().contains(needle)) return true;
  return rollNo != null && rollNo.toLowerCase().contains(needle);
}
