// AOS26: what a list shows when it has nothing yet (#131): a short title, one
// sentence on what goes here, and the one action that fills it.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.body,
    this.icon = Icons.inbox_outlined,
    this.titleKey,
    this.actionIcon,
    this.actionLabel,
    this.actionKey,
    this.onAction,
    this.secondAction,
  });

  final String title;
  final String? body;

  /// Shown in a light blue circle above the title, as in the redesign.
  final IconData icon;
  final IconData? actionIcon;

  /// Kept on the title so tests and older keys still find the empty look.
  final Key? titleKey;
  final String? actionLabel;
  final Key? actionKey;
  final VoidCallback? onAction;

  /// Another way to fill the list, as a quiet button under the main one.
  final ({Key key, String label, VoidCallback onPressed})? secondAction;

  @override
  Widget build(BuildContext context) {
    final action = actionLabel != null && onAction != null
        ? FilledButton.icon(
            key: actionKey,
            onPressed: onAction,
            // The one main action here is the warm amber button (Bright theme).
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.bgAccent,
              foregroundColor: AppColors.textPrimary,
              minimumSize: const Size(0, AppSizes.buttonHeight),
            ),
            icon: Icon(actionIcon ?? Icons.add),
            label: Text(actionLabel!),
          )
        : null;
    return LayoutBuilder(
      // Scrolls so a pull-to-refresh around it still works, and sits in the
      // middle of the space like the mockup.
      builder: (context, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight.isFinite ? box.maxHeight : 0),
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.space8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleIcon(icon: icon, background: AppColors.bgBrandMuted, color: AppColors.textBrand),
                const SizedBox(height: AppSizes.space5),
                Text(title, key: titleKey, style: AppText.title.copyWith(fontSize: 20), textAlign: TextAlign.center),
                if (body case final body?) ...[
                  const SizedBox(height: AppSizes.space3),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: Text(body, style: AppText.secondary.copyWith(fontSize: 15, height: 1.45), textAlign: TextAlign.center),
                  ),
                ],
                if (action != null) ...[const SizedBox(height: AppSizes.space5), action],
                if (secondAction case final second?) ...[
                  const SizedBox(height: AppSizes.space3),
                  TextButton(key: second.key, onPressed: second.onPressed, child: Text(second.label)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An 88 px circle with an icon in it, for the empty and offline looks.
class CircleIcon extends StatelessWidget {
  const CircleIcon({super.key, required this.icon, required this.background, required this.color});

  final IconData icon;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: 40, color: color),
      ),
    );
  }
}

/// A list that failed to refresh keeps its rows and says so above them
/// (#131), with Retry.
class RefreshErrorBanner extends StatelessWidget {
  const RefreshErrorBanner({super.key, required this.message, required this.onRetry, this.retryKey});

  final String message;
  final VoidCallback onRetry;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSizes.space4, AppSizes.space3, AppSizes.space4, 0),
      child: Semantics(
        liveRegion: true,
        child: Container(
          key: const Key('refresh-error'),
          padding: const EdgeInsets.fromLTRB(14, AppSizes.space1, AppSizes.space1, AppSizes.space1),
          decoration: BoxDecoration(
            color: AppColors.bgDangerSubtle,
            border: Border.all(color: AppColors.bgDangerMuted),
            borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
          ),
          child: Row(
            children: [
              Expanded(child: Text(message, style: AppText.secondary.copyWith(color: AppColors.textDangerStrong))),
              TextButton(
                key: retryKey,
                style: TextButton.styleFrom(foregroundColor: AppColors.textDangerStrong),
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
