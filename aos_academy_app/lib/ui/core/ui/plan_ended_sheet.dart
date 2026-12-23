// AOS26: the Blocked action sheet (A-03 · Blocked action): with an ended
// plan, Add student and New assessment stop here at once, with Renew plan
// and Not now, instead of opening a form the server would refuse on save.

import 'package:material_ui/material_ui.dart';

import '../../../routing/routes.dart';
import '../themes/app_theme.dart';

/// Opens [route], or with an ended plan the sheet instead (AD-4). Every button
/// for something an ended plan blocks opens its screen through here.
Future<void> openUnlessPlanEnded(BuildContext context, String route, {required bool planEnded}) async {
  if (planEnded) return _showPlanEndedSheet(context);
  await Navigator.of(context).pushNamed(route);
}

/// Shows the sheet. Renew plan opens Renew; Not now closes it.
Future<void> _showPlanEndedSheet(BuildContext context) async {
  final renew = await showModalBottomSheet<bool>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        key: const Key('plan-ended-sheet'),
        padding: const EdgeInsets.all(AppSizes.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Your plan has ended', style: AppText.heading),
            const SizedBox(height: AppSizes.space2),
            const Text(
              'Renew to add students and send assessments again.',
              style: AppText.secondary,
            ),
            const SizedBox(height: AppSizes.space6),
            FilledButton(
              key: const Key('plan-ended-renew'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Renew plan'),
            ),
            const SizedBox(height: AppSizes.space2),
            TextButton(
              key: const Key('plan-ended-not-now'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    ),
  );
  if (renew == true && context.mounted) await Navigator.of(context).pushNamed(Routes.renew);
}
