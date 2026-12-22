// AOS26: shared snackbar helper that replaces any message currently shown.

import 'package:material_ui/material_ui.dart';

/// With [onUndo], the message offers Undo for about five seconds (#132):
/// reversible work happens at once instead of asking first.
void showMessage(BuildContext context, String? text, {VoidCallback? onUndo}) {
  if (text == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 5),
        action: onUndo == null ? null : SnackBarAction(key: const Key('message-undo'), label: 'Undo', onPressed: onUndo),
      ),
    );
}
