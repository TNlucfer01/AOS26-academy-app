// AOS26: shared snackbar helper that replaces any message currently shown.

import 'package:material_ui/material_ui.dart';

void showMessage(BuildContext context, String? text) {
  if (text == null) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
