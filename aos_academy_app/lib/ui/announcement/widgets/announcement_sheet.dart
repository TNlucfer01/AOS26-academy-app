// AOS26: the New announcement sheet (#140): the text, who gets it, and Send.

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/result.dart';
import '../../../utils/text.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/refusal_panel.dart';
import '../view_models/announcement_viewmodel.dart';

/// "Announcement sent to 18 families.", and how many it didn't reach.
String announcementSentWords(AnnouncementSent result) {
  final failed = plural(result.failed, 'family', 'families');
  if (result.sent == 0) return "The announcement didn't reach $failed. Please try again.";
  final sent = 'Announcement sent to ${plural(result.sent, 'family', 'families')}.';
  return result.failed == 0 ? sent : "$sent It didn't reach $failed.";
}

class AnnouncementSheet extends StatefulWidget {
  const AnnouncementSheet({super.key, required this.viewModel});

  final AnnouncementViewModel viewModel;

  @override
  State<AnnouncementSheet> createState() => _AnnouncementSheetState();
}

class _AnnouncementSheetState extends State<AnnouncementSheet> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.send.addListener(_closeWhenSent);
  }

  @override
  void dispose() {
    widget.viewModel.send.removeListener(_closeWhenSent);
    super.dispose();
  }

  void _closeWhenSent() {
    final result = widget.viewModel.send.result;
    if (result is Ok<AnnouncementSent> && mounted) Navigator.of(context).pop(result.value);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.send]),
      builder: (context, _) {
        final left = viewModel.charactersLeft;
        final refusal = viewModel.refusal;
        return SingleChildScrollView(
          key: const Key('announcement-sheet'),
          padding: EdgeInsets.only(
            left: AppSizes.space4,
            right: AppSizes.space4,
            top: AppSizes.space4,
            bottom: MediaQuery.viewInsetsOf(context).bottom + AppSizes.space4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('New announcement', style: AppText.heading),
              const SizedBox(height: AppSizes.space4),
              TextField(
                key: const Key('announcement-text'),
                onChanged: viewModel.write,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Message',
                  hintText: 'For example: Holiday on 26 January',
                  alignLabelWithHint: true,
                  counterText: left < 0 ? null : '${plural(left, 'character')} left',
                  errorText: left < 0 ? '${plural(-left, 'character')} too many' : viewModel.fieldError('text'),
                ),
              ),
              const SizedBox(height: AppSizes.space4),
              DropdownButtonFormField<int?>(
                key: const Key('announcement-audience'),
                initialValue: viewModel.level,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Send to', errorText: viewModel.fieldError('level'), errorMaxLines: 3),
                items: [
                  for (final a in viewModel.audiences) DropdownMenuItem(value: a.value, child: Text(a.name)),
                ],
                onChanged: viewModel.chooseLevel,
              ),
              if (refusal != null) ...[
                const SizedBox(height: AppSizes.space4),
                RefusalPanel(refusal: refusal),
              ],
              const SizedBox(height: AppSizes.space4),
              FilledButton(
                key: const Key('announcement-send'),
                onPressed: viewModel.canSend ? viewModel.send.execute : null,
                child: BusyLabel(busy: viewModel.send.running, label: viewModel.sendWords),
              ),
            ],
          ),
        );
      },
    );
  }
}
