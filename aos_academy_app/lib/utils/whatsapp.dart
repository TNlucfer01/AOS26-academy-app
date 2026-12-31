// AOS26: a WhatsApp chat link (AD-4 Help and paused login) and a call link for
// a phone number.

const noWhatsAppMessage = "WhatsApp didn't open. Is it on this phone?";

/// wa.me wants the number as digits only, with the country code. Returns null
/// when there is no number to call.
Uri? whatsappLink(String? number) {
  if (number == null) return null;
  var digits = number.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 10) digits = '91$digits'; // an Indian mobile without +91
  return digits.isEmpty ? null : Uri.parse('https://wa.me/$digits');
}

/// Opens the phone's dialler with [number] filled in.
Uri phoneLink(String number) => Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
