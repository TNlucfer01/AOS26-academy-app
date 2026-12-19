// AOS26: shared initial loading spinner / retry error shell for screens that
// load data from the server before showing their body.

import 'package:material_ui/material_ui.dart';

import '../../../utils/command.dart';
import '../themes/app_theme.dart';
import 'error_message.dart';

class AsyncLoadView extends StatelessWidget {
  const AsyncLoadView({
    super.key,
    required this.running,
    required this.error,
    required this.onRetry,
    this.retryKey,
  });

  final bool running;
  final String? error;
  final VoidCallback onRetry;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    if (running) return const Center(child: CircularProgressIndicator());
    return Padding(
      padding: const EdgeInsets.all(AppSizes.space6),
      child: Center(
        child: ErrorMessage(
          message: error ?? defaultErrorMessage,
          retryKey: retryKey,
          onRetry: onRetry,
        ),
      ),
    );
  }
}
