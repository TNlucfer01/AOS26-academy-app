// AOS26: subtle warning callout box shared by screens and refusal panels. It
// is the warning tone of Callout.

import 'package:material_ui/material_ui.dart';

import 'callout.dart';

class WarningBox extends StatelessWidget {
  const WarningBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Callout(child: child);
}
