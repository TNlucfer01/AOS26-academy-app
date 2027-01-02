// AOS26: the title in a page's blue header (AD-42). Flutter keeps it to one
// line and cuts it, so a long name wraps here, and shrinks when its lines
// don't fit in the header.

import 'package:material_ui/material_ui.dart';

class HeaderTitle extends StatelessWidget {
  const HeaderTitle(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, room) {
        final style = DefaultTextStyle.of(context).style;
        bool fits(double size) {
          final painter = TextPainter(
            text: TextSpan(text: words, style: style.copyWith(fontSize: size)),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout(maxWidth: room.maxWidth);
          final fits = painter.minIntrinsicWidth <= room.maxWidth && painter.height <= room.maxHeight;
          painter.dispose();
          return fits;
        }

        var size = style.fontSize!;
        while (size > 1 && !fits(size)) {
          size -= 1;
        }
        return Text(words, softWrap: true, overflow: TextOverflow.visible, style: TextStyle(fontSize: size));
      },
    );
  }
}
