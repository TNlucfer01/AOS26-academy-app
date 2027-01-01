// AOS26: shared helper to execute a screen command and report its outcome.

import 'package:material_ui/material_ui.dart';

import '../../utils/command.dart';
import '../../utils/result.dart';
import 'command_api_error.dart';
import 'ui/snackbar.dart';

/// Runs [command], checks [context.mounted], and shows either [success] (if
/// provided) or the command's error message. Returns the [Ok] value or null.
Future<T?> runAndReport<T>(
  BuildContext context,
  Command0<T> command, {
  String Function(T value)? success,
}) async {
  await command.execute();
  if (!context.mounted) return null;
  return _report(context, command, success);
}

/// Runs [command] with [arg], checks [context.mounted], and shows either
/// [success] (if provided) or the command's error message.
Future<T?> runAndReport1<T, A>(
  BuildContext context,
  Command1<T, A> command,
  A arg, {
  String Function(T value)? success,
}) async {
  await command.execute(arg);
  if (!context.mounted) return null;
  return _report(context, command, success);
}

T? _report<T>(
  BuildContext context,
  Command<T> command,
  String Function(T value)? success,
) {
  switch (command.result) {
    case Ok(:final value):
      if (success != null) {
        showMessage(context, success(value));
      } else {
        // An earlier failure stays until it is closed; it is over now.
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
      }
      return value;
    default:
      showMessage(context, command.errorMessage, failed: true);
      return null;
  }
}
