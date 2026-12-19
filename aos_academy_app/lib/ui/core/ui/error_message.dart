// AOS26: a message with an optional Try again button, shared by every screen
// that loads from the server.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.message, this.onRetry, this.retryKey});

  final String message;
  final VoidCallback? onRetry;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(message, style: AppText.body, textAlign: TextAlign.center),
        if (onRetry != null) ...[
          const SizedBox(height: AppSizes.space6),
          FilledButton(key: retryKey, onPressed: onRetry, child: const Text('Try again')),
        ],
      ],
    );
  }
}
