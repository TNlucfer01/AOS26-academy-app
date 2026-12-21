// AOS26: a section heading on a scrolling page, such as "Needs you" on Home
// or "Tests" on a student's page: the same size and space above on every
// screen.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.first = false});

  final String text;

  /// The first section on a page needs no space above it.
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: first ? 0 : AppSizes.space6, bottom: AppSizes.space2),
      child: Semantics(header: true, child: Text(text, style: AppText.heading)),
    );
  }
}
