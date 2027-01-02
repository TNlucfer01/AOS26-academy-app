// AOS26: one message to a family, opened from Messages: what it was, who it
// went to, when and how, and the text exactly as the family got it.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/promote.dart';
import '../../../utils/dates.dart';
import '../../../utils/format.dart';
import '../../core/text_fit.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/info_row.dart';

/// Opens [message] in a sheet from the bottom.
Future<void> showMessageDetail(BuildContext context, FamilyMessage message) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => MessageDetailSheet(message: message),
    );

/// The badge colour for a kind of message, in the list and opened.
BadgeTone messageTone(FamilyMessageKind kind) => switch (kind) {
      FamilyMessageKind.login => BadgeTone.neutral,
      FamilyMessageKind.levelChange => BadgeTone.accent,
      FamilyMessageKind.plan => BadgeTone.warning,
      FamilyMessageKind.announcement || FamilyMessageKind.other => BadgeTone.brand,
    };

class MessageDetailSheet extends StatelessWidget {
  const MessageDetailSheet({super.key, required this.message});

  final FamilyMessage message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final subject = m.subject;
    final text = m.text;
    final labelWidth = math.max(72.0, widestWordIn(context, 'To How When', AppText.secondary) + AppSizes.space2);
    Widget fact(String label, String value, {Key? key, Color? color}) => Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.space2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: labelWidth, child: Text(label, style: AppText.secondary)),
              Expanded(child: Text(value, key: key, style: AppText.body.copyWith(color: color))),
            ],
          ),
        );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, scroll) => ListView(
        key: const Key('message-detail'),
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(AppSizes.space4, 0, AppSizes.space4, AppSizes.space6),
        children: [
          Align(alignment: Alignment.centerLeft, child: StatusBadge(words: m.triggerWords, tone: messageTone(m.kind))),
          const SizedBox(height: AppSizes.space3),
          Text(
            m.title,
            style: AppText.heading,
          ),
          const SizedBox(height: AppSizes.space4),
          fact('To', m.channel == 'in_app' ? "${m.studentName}'s family, in the Student app" : formatPhone(m.recipient)),
          fact('How', m.deliveryWords, key: const Key('message-detail-delivery'),
              color: m.failed ? AppColors.textDanger : null),
          fact('When', formatDayTime(m.createdAt)),
          const SizedBox(height: AppSizes.space3),
          Container(
            key: const Key('message-detail-text'),
            padding: const EdgeInsets.all(AppSizes.space4),
            decoration: BoxDecoration(
              color: AppColors.bgSubtle,
              borderRadius: BorderRadius.circular(AppSizes.radiusLarge),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: text == null
                ? Text(
                    m.kind == FamilyMessageKind.login
                        ? "A login's text isn't kept, because it holds the password."
                        : "This message's text wasn't kept.",
                    style: AppText.secondary,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subject != null && subject.isNotEmpty) ...[
                        Text(subject, style: AppText.label),
                        const SizedBox(height: AppSizes.space2),
                      ],
                      Text(text, style: AppText.body),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
