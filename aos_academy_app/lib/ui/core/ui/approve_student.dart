// AOS26: Approve a waiting student (#9) after confirming: the login shows
// once, or the server's refusal with its ways out. From a row on Students and
// from Needs you on Home (AD-40).

import 'package:material_ui/material_ui.dart';

import '../../../utils/result.dart';
import '../student_approval.dart';
import '../themes/app_theme.dart';
import 'dialog_button.dart';
import 'login_once_view.dart';
import 'refusal_panel.dart';

Future<void> approveStudent(
  BuildContext context,
  StudentApproval approval, {
  required int id,
  required String name,
  required String levelName,
  String? rollNo,
}) async {
  final sendTo = await approval.sendsTo(id);
  if (!context.mounted) return;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const Key('approve-confirm-dialog'),
      title: Text('Approve $name?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rollNo != null && rollNo.isNotEmpty
                ? '$levelName · Roll number $rollNo'
                : levelName,
            style: AppText.label,
          ),
          const SizedBox(height: AppSizes.space2),
          const Text(
            'They can log in after this. The password is shown only once.',
            style: AppText.body,
          ),
          const SizedBox(height: AppSizes.space2),
          Text(sendTo, key: const Key('approve-send-to'), style: AppText.label),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('approve-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('approve-confirm'),
          style: dialogButtonStyle(),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Approve'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await approval.approve.execute(id);
  if (!context.mounted) return;
  switch (approval.approve.result) {
    case Ok(:final value) when value.login != null:
      await showLoginOnce(context, studentName: value.student.name, login: value.login!);
    case Failure():
      final refusal = approval.refusal;
      if (refusal == null) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          content: RefusalPanel(refusal: refusal),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close'))],
        ),
      );
    default:
      break;
  }
}
