// AOS26: shared initial loading spinner / retry error shell for screens that
// load data from the server before showing their body.

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../utils/command.dart';
import '../themes/app_theme.dart';
import 'error_message.dart';

class AsyncLoadView extends StatefulWidget {
  const AsyncLoadView({
    super.key,
    required this.running,
    required this.error,
    required this.onRetry,
    this.retryKey,
    this.loadingMessage = 'Loading...',
    this.slowMessage = 'This is taking longer than usual. You can wait or retry.',
    this.slowAfter = const Duration(seconds: 4),
  });

  final bool running;
  final String? error;
  final VoidCallback onRetry;
  final Key? retryKey;
  final String loadingMessage;
  final String slowMessage;
  final Duration slowAfter;

  @override
  State<AsyncLoadView> createState() => _AsyncLoadViewState();
}

class _AsyncLoadViewState extends State<AsyncLoadView> {
  Timer? _slowTimer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant AsyncLoadView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.running != oldWidget.running || widget.slowAfter != oldWidget.slowAfter) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _slowTimer?.cancel();
    _slowTimer = null;
    if (!widget.running) {
      if (_slow) setState(() => _slow = false);
      return;
    }
    _slow = false;
    _slowTimer = Timer(widget.slowAfter, () {
      if (mounted && widget.running) {
        setState(() => _slow = true);
      }
    });
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.running) {
      return Padding(
        padding: const EdgeInsets.all(AppSizes.space6),
        child: Align(
          alignment: Alignment.topCenter,
          child: Column(
            key: const Key('async-load-skeleton'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Rows shaped like the list that is coming (#131), not a spinner.
              for (var i = 0; i < 4; i++) const _SkeletonRow(),
              const SizedBox(height: AppSizes.space3),
              Text(
                _slow ? widget.slowMessage : widget.loadingMessage,
                key: Key(_slow ? 'async-load-slow' : 'async-load-message'),
                textAlign: TextAlign.center,
                style: AppText.secondary,
              ),
              if (_slow) ...[
                const SizedBox(height: AppSizes.space3),
                OutlinedButton(
                  key: widget.retryKey,
                  onPressed: widget.onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (widget.error == offlineErrorMessage) {
      return Padding(
        padding: const EdgeInsets.all(AppSizes.space6),
        child: Center(
          child: Column(
            key: const Key('async-load-offline'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.wifi_off_outlined, size: AppSizes.space8, color: AppColors.textSecondary),
              const SizedBox(height: AppSizes.space3),
              const Text("You're offline", style: AppText.heading, textAlign: TextAlign.center),
              const SizedBox(height: AppSizes.space2),
              const Text('Check your internet, then try again.', style: AppText.secondary, textAlign: TextAlign.center),
              const SizedBox(height: AppSizes.space6),
              FilledButton(key: widget.retryKey, onPressed: widget.onRetry, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(AppSizes.space6),
      child: Center(
        child: ErrorMessage(
          message: widget.error ?? defaultErrorMessage,
          retryKey: widget.retryKey,
          onRetry: widget.onRetry,
        ),
      ),
    );
  }
}

/// One grey placeholder row: a round avatar and two lines of text.
class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor) => FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: widthFactor,
          child: Container(
            height: AppSizes.space3,
            decoration: BoxDecoration(color: AppColors.bgSubtle, borderRadius: BorderRadius.circular(AppSizes.radius)),
          ),
        );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.space3),
        child: Row(
          children: [
            Container(
              width: AppSizes.space8,
              height: AppSizes.space8,
              decoration: const BoxDecoration(color: AppColors.bgSubtle, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSizes.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [bar(0.6), const SizedBox(height: AppSizes.space2), bar(0.4)],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
