// AOS26: a form longer than the screen, such as Add student. Every field
// stays built while it is scrolled away, so [showFirstProblem] can reach one
// that is off screen.

import 'package:material_ui/material_ui.dart';

class FormView extends StatelessWidget {
  const FormView({super.key, required this.padding, required this.children});

  final EdgeInsets padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

/// Scrolls to the first of [fields] that [errorOf] finds a problem with and
/// puts the cursor in it. The save button sits at the bottom, so without this
/// a problem higher up is off screen and the tap seems to do nothing.
/// [fields] go in the order they show.
void showFirstProblem(Map<String, FocusNode> fields, String? Function(String field) errorOf) {
  for (final MapEntry(key: field, value: node) in fields.entries) {
    if (errorOf(field) == null) continue;
    // After the next frame, once the error's words have their place.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final context = node.context;
      if (context == null || !context.mounted) return;
      await Scrollable.ensureVisible(context, alignment: 0.2, duration: const Duration(milliseconds: 200));
      if (context.mounted) node.requestFocus();
    });
    return;
  }
}
