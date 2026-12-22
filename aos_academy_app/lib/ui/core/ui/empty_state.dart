// AOS26: what a list shows when it has nothing yet (#131): a short title, one
// sentence on what goes here, and the one action that fills it.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    this.titleKey,
    this.actionLabel,
    this.actionKey,
    this.onAction,
  });

  final String title;
  final String body;

  /// Kept on the title so tests and older keys still find the empty look.
  final Key? titleKey;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      // Scrolls so a pull-to-refresh around it still works.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSizes.space6),
      children: [
        const SizedBox(height: AppSizes.space8),
        Text(title, key: titleKey, style: AppText.heading, textAlign: TextAlign.center),
        const SizedBox(height: AppSizes.space2),
        Text(body, style: AppText.secondary, textAlign: TextAlign.center),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: AppSizes.space6),
          Center(
            child: FilledButton(key: actionKey, onPressed: onAction, child: Text(actionLabel!)),
          ),
        ],
      ],
    );
  }
}
