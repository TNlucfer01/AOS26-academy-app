// AOS26: Edit student (ticket #11).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/form_view.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/step_flow.dart';
import '../view_models/edit_student_viewmodel.dart';

class EditStudentScreen extends StatefulWidget {
  const EditStudentScreen({super.key, required this.viewModel});

  final EditStudentViewModel viewModel;

  @override
  State<EditStudentScreen> createState() => _EditStudentScreenState();
}

class _EditStudentScreenState extends State<EditStudentScreen> {
  late final d = widget.viewModel.detail;
  late final _name = TextEditingController(text: d.student.name);
  late final _father = TextEditingController(text: d.fatherName ?? '');
  late final _mother = TextEditingController(text: d.motherName ?? '');
  late final _phone = TextEditingController(text: d.parentPhone ?? '');
  late final _whatsapp = TextEditingController(text: d.whatsapp ?? '');
  late final _email = TextEditingController(text: d.email ?? '');

  /// Starts ticked only when the two saved numbers match.
  late bool _sameAsPhone = _phone.text.trim().isNotEmpty && _phone.text.trim() == _whatsapp.text.trim();

  /// The tick as it was at the last save.
  bool _sentSame = false;

  /// The WhatsApp number to save: never what a hidden box held.
  String get _whatsappNumber => _sameAsPhone ? _phone.text : _whatsapp.text;

  /// Each box with what it held when the form opened.
  late final Map<TextEditingController, String> _texts;

  /// Each field's cursor, by the server's name for it, in the order they show.
  final _focus = {
    for (final field in ['name', 'fatherName', 'motherName', 'parentPhone', 'whatsapp', 'email']) field: FocusNode(),
  };

  /// Something changed that would be lost. While a save is on its way Back
  /// leaves at once, so the question can't be up when the save ends.
  bool _unsaved() =>
      !widget.viewModel.save.running &&
      (_whatsappNumber.trim() != (d.whatsapp ?? '').trim() || _texts.entries.any((e) => e.key.text != e.value));

  /// A problem with the WhatsApp number that was sent while its box was hidden
  /// is about the parent phone, so it shows there.
  String? _errorOf(String field) =>
      widget.viewModel.fieldError(field) ??
      (field == 'parentPhone' && _sameAsPhone && _sentSame ? widget.viewModel.fieldError('whatsapp') : null);

  @override
  void initState() {
    super.initState();
    _texts = {
      for (final c in [_name, _father, _mother, _phone, _email]) c: c.text,
    };
    widget.viewModel.save.addListener(_onSaved);
  }

  @override
  void dispose() {
    widget.viewModel.save.removeListener(_onSaved);
    _whatsapp.dispose();
    for (final c in _texts.keys) {
      c.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _onSaved() {
    if (!mounted || widget.viewModel.save.running) return;
    if (widget.viewModel.saved) {
      showMessage(context, '${_name.text.trim()} is saved.');
      return Navigator.of(context).pop();
    }
    showFirstProblem(_focus, _errorOf);
  }

  void _save() {
    _sentSame = _sameAsPhone;
    widget.viewModel.save.execute(NewStudent(
      name: _name.text,
      fatherName: _father.text,
      motherName: _mother.text,
      parentPhone: _phone.text,
      whatsapp: _whatsappNumber,
      email: _email.text,
      level: d.student.level,
    ));
  }

  /// A small heading over a group of fields, as in the redesign (#134).
  Widget _group(String words) => Padding(
        padding: const EdgeInsets.only(top: AppSizes.space2, bottom: AppSizes.space3),
        child: Semantics(header: true, child: Text(words.toUpperCase(), style: AppText.label)),
      );

  Widget _field(String key, String label, TextEditingController c, String field, {TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space4),
      child: TextField(
        key: Key('edit-$key'),
        controller: c,
        focusNode: _focus[field],
        keyboardType: type,
        // The boxes with no type of their own hold names.
        textCapitalization: type == null ? TextCapitalization.words : TextCapitalization.none,
        decoration: InputDecoration(labelText: label, errorText: _errorOf(field)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return StepFlowBackGuard(
      unsaved: _unsaved,
      child: Scaffold(
      appBar: AppBar(title: const HeaderTitle('Edit student')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel.save,
          builder: (context, _) {
            final problem = viewModel.problem;
            return FormView(
              padding: const EdgeInsets.all(AppSizes.space4),
              children: [
                // As in the redesign (#134): who you are editing, and where the
                // level is changed, above the fields.
                Text('Edit ${d.student.name}', style: AppText.title),
                const SizedBox(height: AppSizes.space1),
                Text(
                  '${d.student.levelName}. To change the level, use Change level on '
                  "${d.student.name.split(' ').first}'s page.",
                  style: AppText.secondary,
                ),
                const SizedBox(height: AppSizes.space3),
                _group('Student'),
                _field('name', 'Full name', _name, 'name'),
                _group('Parents'),
                _field('father', "Father's name", _father, 'fatherName'),
                _field('mother', "Mother's name", _mother, 'motherName'),
                _group('Contact'),
                _field('phone', 'Parent phone', _phone, 'parentPhone', type: TextInputType.phone),
                CheckboxListTile(
                  key: const Key('edit-whatsapp-same-as-phone'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('WhatsApp is the same number'),
                  value: _sameAsPhone,
                  onChanged: (checked) => setState(() {
                    _sameAsPhone = checked ?? false;
                    _whatsapp.clear();
                  }),
                ),
                if (!_sameAsPhone) _field('whatsapp', 'WhatsApp', _whatsapp, 'whatsapp', type: TextInputType.phone),
                _field('email', 'Parent email', _email, 'email', type: TextInputType.emailAddress),
                if (problem != null) ...[
                  const SizedBox(height: AppSizes.space4),
                  Text(problem, key: const Key('edit-error'), style: AppText.error),
                ],
                const SizedBox(height: AppSizes.space6),
                FilledButton(
                  key: const Key('edit-save'),
                  onPressed: viewModel.save.running ? null : _save,
                  child: BusyLabel(busy: viewModel.save.running, label: 'Save changes'),
                ),
              ],
            );
          },
        ),
      ),
      ),
    );
  }
}
