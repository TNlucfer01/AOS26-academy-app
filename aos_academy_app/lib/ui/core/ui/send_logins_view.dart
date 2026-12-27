// AOS26: sending many logins (#200): a bar while they go, a way to go on when
// it stopped, and at the end whose email did not go.

import 'package:material_ui/material_ui.dart';

import '../../../utils/text.dart';
import '../login_sender.dart';
import '../themes/app_theme.dart';
import 'callout.dart';
import 'refusal_panel.dart';
import 'section_title.dart';

class SendLoginsView extends StatelessWidget {
  const SendLoginsView({super.key, required this.sender});

  final LoginSender sender;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sender,
      builder: (context, _) => Column(
        key: const Key('send-logins'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: sender.finished ? _end(context) : _progress(context),
      ),
    );
  }

  List<Widget> _progress(BuildContext context) {
    final stopped = sender.stopped;
    return [
      Semantics(
        liveRegion: true,
        child: Text('Sending logins, ${sender.done} of ${sender.total}', style: AppText.heading),
      ),
      const SizedBox(height: AppSizes.space3),
      LinearProgressIndicator(value: sender.total == 0 ? 0 : sender.done / sender.total),
      const SizedBox(height: AppSizes.space3),
      if (stopped == null)
        const Text(
          'Keep this screen open. If it closes, the rest stay waiting approval and you can send them later.',
          style: AppText.secondary,
        )
      else ...[
        RefusalPanel(refusal: stopped),
        const SizedBox(height: AppSizes.space4),
        FilledButton(
          key: const Key('send-logins-resume'),
          onPressed: sender.resume,
          child: Text('Send the other ${sender.total - sender.done}'),
        ),
        const SizedBox(height: AppSizes.space3),
        _close(context, 'Leave them for later'),
      ],
    ];
  }

  List<Widget> _end(BuildContext context) {
    final notEmailed = sender.notEmailed;
    final refused = sender.refused;
    return [
      Callout(
        tone: CalloutTone.success,
        icon: Icons.check_circle_outline,
        child: Text(
          sender.approved == 1
              ? '1 student is approved and has a login.'
              : '${sender.approved} students are approved and have a login.',
        ),
      ),
      const SizedBox(height: AppSizes.space4),
      _close(context, 'Done'),
      if (notEmailed.isNotEmpty) ...[
        SectionTitle('${plural(notEmailed.length, 'login')} not emailed'),
        const Text(
          "You can tell these parents yourself. The username is the roll number. The password is the first 4 letters of the child's name in small letters, then the last 4 digits of the parent's phone.",
          style: AppText.secondary,
        ),
        for (final n in notEmailed) _StudentLine(name: n.student.name, rollNo: n.student.rollNo, words: n.words),
      ],
      if (refused.isNotEmpty) ...[
        const SectionTitle('Not approved'),
        for (final r in refused) _StudentLine(name: r.student.name, rollNo: r.student.rollNo, words: r.words),
      ],
    ];
  }
}

/// Shown only once nothing is being sent any more.
Widget _close(BuildContext context, String label) => OutlinedButton(
      key: const Key('send-logins-close'),
      onPressed: () => Navigator.of(context).pop(),
      child: Text(label),
    );

class _StudentLine extends StatelessWidget {
  const _StudentLine({required this.name, required this.rollNo, required this.words});

  final String name;
  final String? rollNo;
  final String words;

  @override
  Widget build(BuildContext context) {
    final rollNo = this.rollNo;
    return Padding(
      padding: const EdgeInsets.only(top: AppSizes.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rollNo == null ? name : '$name · $rollNo', style: AppText.label),
          Text(words, style: AppText.secondary),
        ],
      ),
    );
  }
}
