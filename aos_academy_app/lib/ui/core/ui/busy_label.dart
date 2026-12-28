// AOS26: a button label that turns into a small spinner while its command runs.

import 'package:material_ui/material_ui.dart';

class BusyLabel extends StatelessWidget {
  const BusyLabel({super.key, required this.busy, required this.label});

  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (!busy) return Text(label);
    // The button's own words colour at full strength: a busy button is
    // disabled, so it is grey (or white), and a white spinner can't be seen.
    final color = DefaultTextStyle.of(context).style.color?.withValues(alpha: 1);
    return SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(strokeWidth: 2, color: color, semanticsLabel: 'Working'),
    );
  }
}
