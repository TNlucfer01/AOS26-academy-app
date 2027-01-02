// AOS26: Send login (#11) asks first where the login goes: Email, WhatsApp or
// both (AD-35), as the owner's website does. The server's own channels start
// ticked. With nothing ticked the login only shows on this screen.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/login_channel.dart';
import '../../../domain/models/student_page.dart';
import '../../../utils/format.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/dialog_button.dart';

/// The channels ticked, or null when the academy pressed Cancel.
Future<Set<LoginChannel>?> askLoginChannels(BuildContext context, StudentPage page) =>
    showDialog<Set<LoginChannel>>(context: context, builder: (_) => _SendLoginDialog(page: page));

class _SendLoginDialog extends StatefulWidget {
  const _SendLoginDialog({required this.page});

  final StudentPage page;

  @override
  State<_SendLoginDialog> createState() => _SendLoginDialogState();
}

class _SendLoginDialogState extends State<_SendLoginDialog> {
  late final Set<LoginChannel> _ticked = {
    for (final c in widget.page.loginChannels)
      if (_addressOf(c) != null) c,
  };

  String? _addressOf(LoginChannel channel) => widget.page.detail.loginAddress(channel);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('send-login-dialog'),
      scrollable: true,
      title: Text('Send a new login to ${widget.page.detail.student.name}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Any older password stops working at once.', style: AppText.body),
          const SizedBox(height: AppSizes.space3),
          const Text('Send login details by', style: AppText.label),
          for (final channel in LoginChannel.values)
            CheckboxListTile(
              key: Key('send-login-${channel.wire}'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(channel.words),
              subtitle: Text(switch (_addressOf(channel)) {
                null => 'Nothing saved for this parent',
                final address => formatPhone(address),
              }),
              value: _ticked.contains(channel),
              onChanged: _addressOf(channel) == null
                  ? null
                  : (ticked) => setState(() => ticked ?? false ? _ticked.add(channel) : _ticked.remove(channel)),
            ),
          if (_ticked.isEmpty)
            const Text(
              'With nothing selected, the login only shows here for you to pass on.',
              key: Key('send-login-only-here'),
              style: AppText.secondary,
            ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('send-login-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('send-login-confirm'),
          style: dialogButtonStyle(),
          onPressed: () => Navigator.of(context).pop(_ticked),
          child: Text(_ticked.isEmpty ? 'Show new login' : 'Send login'),
        ),
      ],
    );
  }
}
