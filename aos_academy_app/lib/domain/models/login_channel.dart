// AOS26: the ways a student's login can go to the parent (AD-35, server D-93).

import 'delivery.dart';

enum LoginChannel {
  email('email', inSentence: 'by email'),
  whatsapp('whatsapp', inSentence: 'by WhatsApp');

  const LoginChannel(this.wire, {required this.inSentence});

  /// The server's name for it.
  final String wire;
  final String inSentence;

  /// "Email" or "WhatsApp".
  String get words => channelName(wire);

  /// The channels the server sends a login on when nobody picks. An older
  /// server doesn't say, and a way this app doesn't know is left out.
  static Set<LoginChannel> setFromJson(Object? raw) => switch (raw) {
        final List<dynamic> wires => {
            for (final c in values)
              if (wires.contains(c.wire)) c,
          },
        _ => values.toSet(),
      };
}
