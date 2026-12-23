// AOS26: a list in a sheet from the bottom, opened by tapping a tile or a row.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// Shows [children] under [title]. A row that opens a screen closes the
/// sheet first, so Back returns to the page underneath.
Future<void> showListSheet(
  BuildContext context, {
  required String title,
  required List<Widget> Function(BuildContext sheet) children,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, scroll) => ListView(
          key: const Key('list-sheet'),
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space6),
          children: [
            Text(title, style: AppText.heading),
            const SizedBox(height: AppSizes.space2),
            ...children(context),
          ],
        ),
      ),
    );

/// Closes the sheet, then opens [route] from the page under it.
void openFromSheet(BuildContext sheet, String route) {
  final navigator = Navigator.of(sheet);
  navigator.pop();
  navigator.pushNamed(route);
}
