// AOS26: the floating button over a list (New assessment, Add student), and
// the room the list leaves under its last row for it (UX review, 21 Dec 2026).
// Under 400 px the button shows only its icon, so it covers less of the rows
// it floats over; the list's bottom room grows with the person's text size,
// so the last row can always scroll clear of the button.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// Below this width the button keeps to its icon.
const listFabNarrowWidth = 400.0;

/// A floating button's own height before the person's text size.
const _fabHeight = 56.0;

/// Room under a list's last row: the gap under the button, the button and a
/// gap above it.
double listFabRoom(BuildContext context) {
  final growth = MediaQuery.textScalerOf(context).scale(AppSizes.space4) / AppSizes.space4;
  return AppSizes.space4 + _fabHeight * math.max(1.0, growth) + AppSizes.space6;
}

/// The floating button in the corner of a list screen. Put it straight into
/// the screen's Stack: it fills the Stack to learn its width, and only the
/// button itself takes taps.
class ListFab extends StatelessWidget {
  const ListFab({
    super.key,
    required this.buttonKey,
    required this.heroTag,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  /// The key on the button itself, for tests and for scrolling to it.
  final Key buttonKey;
  final Object heroTag;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // The Stack's width (the screen, or a split-screen pane), not the window's.
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= listFabNarrowWidth;
          final button = FloatingActionButton.extended(
            key: buttonKey,
            heroTag: heroTag,
            isExtended: wide,
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          );
          return Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.space4),
              // Icon only, the button still says what it does to a screen reader.
              child: wide ? button : Semantics(label: label, child: button),
            ),
          );
        },
      ),
    );
  }
}
