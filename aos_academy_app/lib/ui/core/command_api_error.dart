// AOS26: shared helpers for reading ApiException details from a Command.
// Lives under ui/core/ so neither utils/command.dart nor
// data/services/api/api_exception.dart depends on the other.

import '../../data/services/api/api_exception.dart';
import '../../utils/command.dart';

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
}
