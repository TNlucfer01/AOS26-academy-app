// AOS26: shared snackbar helper that replaces any message currently shown.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// Says [text] at the bottom for about five seconds. With [onUndo] it offers
/// Undo (#132): reversible work happens at once instead of asking first. What
/// [failed] has an icon and stays until it is closed, so it can't be missed.
void showMessage(BuildContext context, String? text, {VoidCallback? onUndo, bool failed = false}) {
  if (text == null) return;
  showMessageOn(ScaffoldMessenger.of(context), text, onUndo: onUndo, failed: failed);
}

/// [showMessage] for work that may end after its screen has closed.
void showMessageOn(ScaffoldMessengerState messenger, String text, {VoidCallback? onUndo, bool failed = false}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: failed
            ? Row(
                children: [
                  const Icon(Icons.error_outline, color: AppColors.textOnBrand),
                  const SizedBox(width: AppSizes.space2),
                  Expanded(child: Text(text)),
                ],
              )
            : Text(text),
        duration: const Duration(seconds: 5),
        // Left out, a message with an action would stay until it is pressed.
        persist: failed,
        showCloseIcon: failed,
        closeIconColor: AppColors.textOnBrand,
        action: onUndo == null ? null : SnackBarAction(key: const Key('message-undo'), label: 'Undo', onPressed: onUndo),
      ),
    );
}
