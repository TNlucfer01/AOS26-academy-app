// AOS26: a password box with the eye that shows or hides what is typed, on
// Login and Change password.

import 'package:material_ui/material_ui.dart';

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.autofillHint,
    this.helper,
    this.error,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String autofillHint;
  final String? helper;
  final String? error;

  /// Set on the last box of a form, where the keyboard's Done sends it.
  final VoidCallback? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _show = false;

  @override
  Widget build(BuildContext context) {
    final send = widget.onSubmitted;
    return TextField(
      controller: widget.controller,
      obscureText: !_show,
      autofillHints: [widget.autofillHint],
      textInputAction: send == null ? TextInputAction.next : TextInputAction.done,
      onSubmitted: send == null ? null : (_) => send(),
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helper,
        errorText: widget.error,
        suffixIcon: IconButton(
          tooltip: _show ? 'Hide password' : 'Show password',
          icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined),
          onPressed: () => setState(() => _show = !_show),
        ),
      ),
    );
  }
}
