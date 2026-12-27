// AOS26: shared helpers for reading ApiException details from a Command.
// Lives under ui/core/ so neither utils/command.dart nor
// data/services/api/api_exception.dart depends on the other.

import '../../data/services/api/api_exception.dart';
import '../../utils/command.dart';

/// Plain UI display data for a server refusal with optional offered actions.
typedef Refusal = ({String message, List<String> offers});

/// The words to show for a failed call: the server's own, or a fallback.
String messageOf(Exception error) => error is ApiException ? error.message : defaultErrorMessage;

extension ApiExceptionRefusal on ApiException {
  Refusal get refusal => (message: message, offers: offers);
}

extension CommandApiError on Command<Object?> {
  /// The [ApiException] from the last failed run, or null.
  ApiException? get apiError => switch (error) {
        final ApiException e => e,
        _ => null,
      };

  /// The server's message for the last failure, a fallback for unexpected
  /// errors, or null if the command has not failed.
  String? get errorMessage => switch (error) {
        final ApiException e => e.message,
        null => null,
        _ => defaultErrorMessage,
      };

  /// The error message targeting [field], or null.
  String? fieldError(String field) {
    final e = apiError;
    return e?.field == field ? e?.message : null;
  }

  /// Non-field [ApiException] as a [Refusal], or null.
  Refusal? get refusal {
    final e = apiError;
    if (e == null || e.field != null) return null;
    return e.refusal;
  }
}
