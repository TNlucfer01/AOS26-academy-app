// AOS26: "WhatsApp is the same number" on Add student and Edit student
// (AD-42): the tick, the number to save, and where its problem shows.

import 'package:material_ui/material_ui.dart';

mixin SameAsPhone<T extends StatefulWidget> on State<T> {
  TextEditingController get phone;
  TextEditingController get whatsapp;

  /// The problem with one field, by the server's name for it.
  String? fieldError(String field);

  bool sameAsPhone = true;

  /// The tick as it was at the last save.
  bool _sentSame = false;

  /// The WhatsApp number to save: never what a hidden box held.
  String get whatsappNumber => sameAsPhone ? phone.text : whatsapp.text;

  /// Call at each save.
  void rememberTick() => _sentSame = sameAsPhone;

  /// A problem with the WhatsApp number that was sent while its box was hidden
  /// is about the parent phone, so it shows there.
  String? errorOf(String field) =>
      fieldError(field) ?? (field == 'parentPhone' && sameAsPhone && _sentSame ? fieldError('whatsapp') : null);

  Widget sameAsPhoneTick(Key key) => CheckboxListTile(
        key: key,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('WhatsApp is the same number'),
        value: sameAsPhone,
        onChanged: (checked) => setState(() {
          sameAsPhone = checked ?? false;
          whatsapp.clear();
        }),
      );
}
