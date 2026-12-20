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
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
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
