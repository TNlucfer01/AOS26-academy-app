// AOS26: tiles or buttons side by side, sharing the width, or under each other
// when a word of theirs doesn't fit that way (AD-42).

import 'package:material_ui/material_ui.dart';

import '../text_fit.dart';
import '../themes/app_theme.dart';

class EvenRow extends StatelessWidget {
  const EvenRow({super.key, required this.labels, required this.style, required this.inset, required this.children});

  /// The words that must fit, in [style].
  final List<String> labels;
  final TextStyle style;

  /// What one child needs beside its words: padding and an icon.
  final double inset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final room = (box.maxWidth - (children.length - 1) * AppSizes.space2) / children.length - inset;
        final stacked = widestWordIn(context, labels.join(' '), style) > room;
        return Flex(
          direction: stacked ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: stacked ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
          spacing: AppSizes.space2,
          children: [for (final child in children) stacked ? child : Expanded(child: child)],
        );
      },
    );
  }
}
