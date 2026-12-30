// AOS26: leaving a step flow (New assessment, Register students; #117), and
// the Back question on one-page forms (Add student, Edit student). The
// app bar shows X: one tap leaves the whole flow, asking "Discard this
// draft?" first only when something is unsaved. The phone's or browser's
// Back goes one step back inside the flow, and from the first step leaves it
// the same way X does. Finishing a flow pops (or replaces) its screen, so one
// Back afterwards lands on the list it started from.

import 'package:material_ui/material_ui.dart';

import '../themes/app_theme.dart';

/// Asks "Leave without saving?". True when the answer is Discard.
Future<bool> confirmDiscard(BuildContext context) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('flow-discard-dialog'),
      title: const Text('Leave without saving?'),
      content: const Text("What you've filled in here isn't saved."),
      actions: [
        TextButton(
          key: const Key('flow-keep-editing'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep editing'),
        ),
        FilledButton(
          key: const Key('flow-discard'),
          // The theme makes buttons full width; in a dialog's row it must size to its text.
          style: FilledButton.styleFrom(minimumSize: const Size(0, AppSizes.buttonHeight)),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Leave'),
        ),
      ],
    ),
  );
  return discard ?? false;
}

/// Asks [confirmDiscard] when [unsaved], then leaves the flow's screen.
/// Returns whether it left.
Future<bool> leaveStepFlow(BuildContext context, {required bool unsaved}) async {
  if (unsaved && !await confirmDiscard(context)) return false;
  if (!context.mounted) return false;
  Navigator.of(context).pop();
  return true;
}

/// The X that leaves a step flow.
class StepFlowCloseButton extends StatelessWidget {
  const StepFlowCloseButton({super.key, required this.unsaved});

  /// Read when pressed, so it is always the current answer.
  final bool Function() unsaved;

  @override
  Widget build(BuildContext context) => IconButton(
        key: const Key('flow-close'),
        tooltip: 'Close',
        icon: const Icon(Icons.close),
        onPressed: () => leaveStepFlow(context, unsaved: unsaved()),
      );
}

/// Takes the phone's and browser's Back inside a step flow: [onStepBack]
/// when there is an earlier step, otherwise leave as X does.
class StepFlowBackGuard extends StatelessWidget {
  const StepFlowBackGuard({
    super.key,
    required this.child,
    required this.unsaved,
    this.hasEarlierStep,
    this.onStepBack,
  });

  final Widget child;
  final bool Function() unsaved;
  final bool Function()? hasEarlierStep;
  final VoidCallback? onStepBack;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return; // the flow finished and popped itself
          if (hasEarlierStep?.call() ?? false) {
            onStepBack?.call();
          } else {
            leaveStepFlow(context, unsaved: unsaved());
          }
        },
        child: child,
      );
}
