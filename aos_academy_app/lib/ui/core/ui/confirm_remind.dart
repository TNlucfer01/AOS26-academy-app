// AOS26: asks before Remind, on a test's page and on Home: one tap would
// message every one of those parents at once (UX check, 27 Dec 2026).

import 'package:material_ui/material_ui.dart';

import '../../../utils/text.dart';
import 'dialog_button.dart';

/// True when the academy wants the parents of [students] students told that
/// [testName] isn't taken yet.
Future<bool> confirmRemind(BuildContext context, {required String testName, required int students}) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('remind-dialog'),
      title: Text('Remind the parents of ${plural(students, 'student')}?'),
      content: Text("They get a message now that $testName isn't taken yet."),
      actions: [
        TextButton(
          key: const Key('remind-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('remind-confirm'),
          style: dialogButtonStyle(),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Send reminder'),
        ),
      ],
    ),
  );
  return sure ?? false;
}
