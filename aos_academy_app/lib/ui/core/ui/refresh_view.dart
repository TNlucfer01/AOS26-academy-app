// AOS26: pull to refresh that says when it failed. What loaded before stays
// on screen, with a line and Retry above it, so old numbers never pass for
// new ones.

import 'package:material_ui/material_ui.dart';

import 'empty_state.dart';

class RefreshView extends StatelessWidget {
  const RefreshView({
    super.key,
    required this.error,
    required this.errorWords,
    required this.onRefresh,
    required this.child,
  });

  /// The last load's error, or null when it worked or is still running.
  final String? error;

  /// What the line above [child] says when [error] is set.
  final String errorWords;
  final Future<void> Function() onRefresh;

  /// What loaded before; something that scrolls.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null)
          RefreshErrorBanner(message: errorWords, retryKey: const Key('refresh-retry'), onRetry: onRefresh),
        Expanded(child: RefreshIndicator(onRefresh: onRefresh, child: child)),
      ],
    );
  }
}
