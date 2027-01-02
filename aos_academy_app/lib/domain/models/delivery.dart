// AOS26: one way to say where a message went and how it went (#116), used by
// Messages sent, the student page and the one-time login view:
//   "Email · asha.p@gmail.com · Sent"
//   "Email · Not sent: no address on file"
//   "WhatsApp · 98765 43210 · Not sent: number not on WhatsApp"
//   "Student app · Seen 19 Dec" or "Student app · Not seen yet"
// It never shows "null" or an empty destination.

import '../../utils/dates.dart';
import '../../utils/format.dart';

/// The channel's own words when the server sent none.
String channelName(String channel) => switch (channel) {
      'whatsapp' => 'WhatsApp',
      'in_app' => 'Student app',
      _ => 'Email',
    };

/// One delivery: its line, and whether it was not sent.
typedef Delivery = ({String words, bool notSent});

/// The delivery line for one message on one [channel].
String deliveryLine({
  required String channel,
  String? channelWords,
  String? to,
  String? status,
  String? error,
  DateTime? seenAt,
}) =>
    delivery(channel: channel, channelWords: channelWords, to: to, status: status, error: error, seenAt: seenAt).words;

/// How one message on one [channel] went.
Delivery delivery({
  required String channel,
  String? channelWords,
  String? to,
  String? status,
  String? error,
  DateTime? seenAt,
}) {
  final words = (channelWords != null && channelWords.trim().isNotEmpty) ? channelWords.trim() : channelName(channel);
  // Some server reasons already begin "Not sent:", which this line adds itself.
  final said = (error ?? '').trim().replaceFirst(RegExp(r'^Not sent:\s*'), '');
  final reason = said.isEmpty ? null : said;
  final failed = status == 'failed';
  if (channel == 'in_app') {
    if (failed) return (words: '$words · Not sent: ${reason ?? 'not delivered'}', notSent: true);
    return (words: seenAt != null ? '$words · Seen ${formatDayMonth(seenAt)}' : '$words · Not seen yet', notSent: false);
  }
  final dest = formatPhone((to ?? '').trim());
  final how = status == 'sending' ? 'Sending' : 'Sent';
  if (dest.isEmpty) {
    // An older row kept no destination; say only how it went.
    if (!failed && reason == null) return (words: '$words · $how', notSent: false);
    return (words: '$words · Not sent: ${reason ?? 'no address on file'}', notSent: true);
  }
  if (failed) return (words: '$words · $dest · Not sent: ${reason ?? 'not delivered'}', notSent: true);
  return (words: '$words · $dest · $how', notSent: false);
}
