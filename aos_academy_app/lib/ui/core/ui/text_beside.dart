// AOS26: a name with something small at its right, such as a status badge. The
// name wraps; when one of its words doesn't fit beside the other, that goes
// under it (AD-42).

import 'package:material_ui/material_ui.dart';

import '../text_fit.dart';
import '../themes/app_theme.dart';

class TextBeside extends StatelessWidget {
  const TextBeside({super.key, required this.text, required this.style, required this.side, required this.sideWidth, this.textKey});

  final String text;
  final TextStyle style;
  final Key? textKey;
  final Widget side;

  /// How wide [side] is with all its words on one line.
  final double sideWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final words = Text(text, key: textKey, style: style);
        if (widestWordIn(context, text, style) + AppSizes.space2 + sideWidth > box.maxWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [words, const SizedBox(height: AppSizes.space1), side],
          );
        }
        return Row(children: [Expanded(child: words), const SizedBox(width: AppSizes.space2), side]);
      },
    );
  }
}
