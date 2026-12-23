// AOS26: one way to say where a message went and how it went (#116), used by
// Messages sent, the student page and the one-time login view:
//   "Email · asha.p@gmail.com · Sent"
//   "Email · Not sent: no address on file"
//   "WhatsApp · 98765 43210 · Not sent: number not on WhatsApp"
//   "In-app · Seen 19 Dec" or "In-app · Not seen yet"
// It never shows "null" or an empty destination.

import '../../utils/dates.dart';

/// The channel's own words when the server sent none.
String channelName(String channel) => switch (channel) {
      'whatsapp' => 'WhatsApp',
      'in_app' => 'In-app',
      _ => 'Email',
    };

/// The delivery line for one message on one [channel].
String deliveryLine({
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
    if (failed) return '$words · Not sent: ${reason ?? 'not delivered'}';
    return seenAt != null ? '$words · Seen ${formatDayMonth(seenAt)}' : '$words · Not seen yet';
  }
  final dest = (to ?? '').trim();
  if (dest.isEmpty) {
    // An older row kept no destination; say only how it went.
    if (!failed && reason == null) return status == 'sending' ? '$words · Sending' : '$words · Sent';
    return '$words · Not sent: ${reason ?? 'no address on file'}';
  }
  if (failed) return '$words · $dest · Not sent: ${reason ?? 'not delivered'}';
  if (status == 'sending') return '$words · $dest · Sending';
  return '$words · $dest · Sent';
}
