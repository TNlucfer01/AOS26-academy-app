// AOS26: A-07 Add student (ticket #9).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../../../routing/routes.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/form_view.dart';
import '../../core/ui/header_title.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refusal_panel.dart';
import '../../core/ui/snackbar.dart';
import '../../core/ui/step_flow.dart';
import '../../core/ui/warning_box.dart';
import '../view_models/add_student_viewmodel.dart';

class AddStudentScreen extends StatefulWidget {
  const AddStudentScreen({super.key, required this.viewModel});

  final AddStudentViewModel viewModel;

  @override
  State<AddStudentScreen> createState() => _AddStudentScreenState();
}

class _AddStudentScreenState extends State<AddStudentScreen> {
  final _name = TextEditingController();
  final _father = TextEditingController();
  final _mother = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _email = TextEditingController();
  int? _level;
  bool _sameAsPhone = true;

  /// The tick as it was at the last save.
  bool _sentSame = true;

  /// The WhatsApp number to save: never what a hidden box held.
  String get _whatsappNumber => _sameAsPhone ? _phone.text : _whatsapp.text;

  List<TextEditingController> get _texts => [_name, _father, _mother, _phone, _whatsapp, _email];

  /// Each field's cursor, by the server's name for it, in the order they show.
  final _focus = {
    for (final field in ['name', 'level', 'fatherName', 'motherName', 'parentPhone', 'whatsapp', 'email'])
      field: FocusNode(),
  };

  /// Something is filled in that would be lost. While a save is on its way
  /// Back leaves at once, so the question can't be up when the save ends.
  bool _unsaved() =>
      !widget.viewModel.save.running && (_level != null || _texts.any((c) => c.text.trim().isNotEmpty));

  void _showFirstProblem() => showFirstProblem(_focus, _errorOf);

  /// A problem with the WhatsApp number that was sent while its box was hidden
  /// is about the parent phone, so it shows there.
  String? _errorOf(String field) =>
      widget.viewModel.fieldError(field) ??
      (field == 'parentPhone' && _sameAsPhone && _sentSame ? widget.viewModel.fieldError('whatsapp') : null);

  @override
  void initState() {
    super.initState();
    widget.viewModel.save.addListener(_onSaved);
  }

  @override
  void dispose() {
    widget.viewModel.save.removeListener(_onSaved);
    for (final c in _texts) {
      c.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  Future<void> _onSaved() async {
    if (!mounted || widget.viewModel.save.running) return;
    final saved = widget.viewModel.saved;
    if (saved == null) return _showFirstProblem();
    final login = saved.login;
    if (login != null) {
      await showLoginOnce(context, studentName: saved.student.name, login: login);
    } else {
      showMessage(context, '${saved.student.name} is saved and waiting approval.');
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _save({required bool approve}) {
    final level = _level;
    _sentSame = _sameAsPhone;
    widget.viewModel.submit(
      NewStudent(
        name: _name.text,
        fatherName: _father.text,
        motherName: _mother.text,
        parentPhone: _phone.text,
        whatsapp: _whatsappNumber,
        email: _email.text,
        level: level ?? -1, // no level chosen: submit flags it on the field
      ),
      approve: approve,
    );
    if (!widget.viewModel.save.running) _showFirstProblem();
  }

  Widget _field(
    String key,
    String label,
    TextEditingController c,
    String field, {
    TextInputType? type,
    String? helper,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space4),
      child: TextField(
        key: Key('add-$key'),
        controller: c,
        focusNode: _focus[field],
        keyboardType: type,
        // The boxes with no type of their own hold names.
        textCapitalization: type == null ? TextCapitalization.words : TextCapitalization.none,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          helperText: helper,
          errorText: _errorOf(field),
        ),
      ),
    );
  }

  /// A small heading over a group of fields, as in the redesign (#134).
  Widget _group(String words) => Padding(
        padding: const EdgeInsets.only(top: AppSizes.space2, bottom: AppSizes.space3),
        child: Semantics(header: true, child: Text(words.toUpperCase(), style: AppText.label)),
      );

  /// Opens in place of this form, so Done there goes back to Students.
  Future<void> _openImport() async {
    if (_unsaved() && !await confirmDiscard(context)) return;
    if (!mounted) return;
    await Navigator.of(context).pushReplacementNamed(Routes.importStudents);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return StepFlowBackGuard(
      unsaved: _unsaved,
      child: Scaffold(
      appBar: AppBar(title: const HeaderTitle('Add student')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([viewModel, viewModel.save]),
          builder: (context, _) {
            final refusal = viewModel.refusal;
            final running = viewModel.save.running;
            return FormView(
              padding: const EdgeInsets.all(AppSizes.space4),
              children: [
                OutlinedButton.icon(
                  key: const Key('add-import'),
                  onPressed: running ? null : _openImport,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: const Text('Many students? Import from Excel'),
                ),
                const SizedBox(height: AppSizes.space4),
                const Text('All fields are required.', style: AppText.secondary),
                const SizedBox(height: AppSizes.space3),
                _group('Student'),
                _field('name', 'Full name', _name, 'name'),
                DropdownButtonFormField<int>(
                  key: const Key('add-level'),
                  initialValue: _level,
                  focusNode: _focus['level'],
                  decoration: InputDecoration(labelText: 'Level', errorText: viewModel.fieldError('level')),
                  items: [
                    for (final l in AddStudentViewModel.levels) DropdownMenuItem(value: l.value, child: Text(l.name)),
                  ],
                  onChanged: (l) => setState(() => _level = l),
                ),
                const SizedBox(height: AppSizes.space4),
                _group('Parents'),
                _field('father', "Father's name", _father, 'fatherName'),
                _field('mother', "Mother's name", _mother, 'motherName'),
                _group('Contact'),
                _field(
                  'phone',
                  'Parent phone',
                  _phone,
                  'parentPhone',
                  type: TextInputType.phone,
                  helper: _sameAsPhone ? 'The login is sent to this number.' : null,
                ),
                CheckboxListTile(
                  key: const Key('add-whatsapp-same-as-phone'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('WhatsApp is the same number'),
                  value: _sameAsPhone,
                  onChanged: (checked) => setState(() {
                    _sameAsPhone = checked ?? false;
                    _whatsapp.clear();
                  }),
                ),
                if (!_sameAsPhone)
                  _field(
                    'whatsapp',
                    'WhatsApp',
                    _whatsapp,
                    'whatsapp',
                    type: TextInputType.phone,
                    helper: 'The login is sent here.',
                  ),
                _field(
                  'email',
                  'Parent email',
                  _email,
                  'email',
                  type: TextInputType.emailAddress,
                ),
                const SizedBox(height: AppSizes.space4),
                const WarningBox(
                  key: Key('add-place-notice'),
                  child: Text(
                    'Save for later keeps the student waiting approval, and still uses one of your student places.',
                    style: AppText.body,
                  ),
                ),
                const SizedBox(height: AppSizes.space4),
                if (refusal != null) ...[
                  RefusalPanel(refusal: refusal),
                  const SizedBox(height: AppSizes.space4),
                ],
                FilledButton(
                  key: const Key('add-approve'),
                  onPressed: running ? null : () => _save(approve: true),
                  child: BusyLabel(busy: running && viewModel.lastWasApprove, label: 'Add and send login'),
                ),
                const SizedBox(height: AppSizes.space3),
                OutlinedButton(
                  key: const Key('add-later'),
                  onPressed: running ? null : () => _save(approve: false),
                  child: BusyLabel(busy: running && !viewModel.lastWasApprove, label: 'Save for later'),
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
