// AOS26: a list with its search and filters above it and a bar under it. With
// large text or the keyboard open they may not all fit, so what is above and
// what is under each take at most half the height, and scroll.

import 'package:material_ui/material_ui.dart';

class ListFrame extends StatelessWidget {
  const ListFrame({super.key, required this.top, required this.list, this.bottom});

  final List<Widget> top;
  final Widget list;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        Widget atMostHalf(Widget child) => ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight / 2),
              child: SingleChildScrollView(primary: false, child: child),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            atMostHalf(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: top)),
            Expanded(child: list),
            if (bottom case final bar?) atMostHalf(bar),
          ],
        );
      },
    );
  }
}
