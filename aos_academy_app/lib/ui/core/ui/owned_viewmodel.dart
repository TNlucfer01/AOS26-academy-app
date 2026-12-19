// AOS26: creates a ChangeNotifier view model once for a route, gate branch,
// or modal sheet and disposes it when that subtree leaves the widget tree.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class OwnedViewModel<T extends ChangeNotifier> extends StatelessWidget {
  const OwnedViewModel({super.key, required this.create, required this.builder});

  final T Function(BuildContext context) create;
  final Widget Function(T viewModel) builder;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<T>(
        create: create,
        builder: (context, _) => builder(context.read<T>()),
      );
}
