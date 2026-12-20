// AOS26: small text helpers for UI labels and messages.

/// Returns `"1 <singular>"` or `"$count <plural>"` (defaulting to `<singular>s`).
String plural(int count, String singular, [String? pluralForm]) =>
    '$count ${count == 1 ? singular : (pluralForm ?? '${singular}s')}';
