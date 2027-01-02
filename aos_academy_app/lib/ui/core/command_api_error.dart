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
  /// The [ApiException] from the last failed run, a general one for an
  /// unexpected error, or null if the command has not failed.
  ApiException? get apiError => switch (error) {
        null => null,
        final ApiException e => e,
        _ => const ApiException(status: 0, code: ApiErrorCodes.serverError, message: defaultErrorMessage),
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

  /// The last failure for a screen without boxes: always shown, whatever it is about.
  Refusal? get refusal => refusalBeside((_) => false);

  /// What is left to show beside the screen's own boxes. [hasBox] says whether
  /// the screen shows [fieldError] for that field; a refusal about any other
  /// field ("These students are inactive.") comes back here, so none is dropped.
  Refusal? refusalBeside(bool Function(String field) hasBox) => switch (error) {
        null => null,
        ApiException(:final field?) when hasBox(field) => null,
        final ApiException e => e.refusal,
        _ => (message: defaultErrorMessage, offers: const []),
      };
}
