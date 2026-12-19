// AOS26: A-07 Add student (ticket #9).

import 'package:material_ui/material_ui.dart';

import '../../../domain/models/student.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/busy_label.dart';
import '../../core/ui/login_once_view.dart';
import '../../core/ui/refusal_panel.dart';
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

  @override
  void initState() {
    super.initState();
    widget.viewModel.save.addListener(_onSaved);
  }

  @override
  void dispose() {
    widget.viewModel.save.removeListener(_onSaved);
    for (final c in [_name, _father, _mother, _phone, _whatsapp, _email]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _onSaved() async {
    final saved = widget.viewModel.saved;
    if (saved == null || !mounted) return;
    final login = saved.login;
    if (login != null) {
      await showLoginOnce(context, studentName: saved.student.name, login: login);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${saved.student.name} is saved and waiting approval.')),
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _save({required bool approve}) {
    final level = _level;
    widget.viewModel.save.execute((
      student: NewStudent(
        name: _name.text,
        fatherName: _father.text,
        motherName: _mother.text,
        parentPhone: _phone.text,
        whatsapp: _whatsapp.text,
        email: _email.text,
        level: level ?? -1, // no level chosen: the server says so on the field
      ),
      approve: approve,
    ));
  }

  Widget _field(String key, String label, TextEditingController c, String field, {TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.space4),
      child: TextField(
        key: Key('add-$key'),
        controller: c,
        keyboardType: type,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label, errorText: widget.viewModel.fieldError(field)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return Scaffold(
      appBar: AppBar(title: const Text('Add student')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel.save,
          builder: (context, _) {
            final error = viewModel.error;
            final running = viewModel.save.running;
            return ListView(
              padding: const EdgeInsets.all(AppSizes.space4),
              children: [
                _field('name', "Student's name", _name, 'name'),
                _field('father', "Father's name", _father, 'fatherName'),
                _field('mother', "Mother's name", _mother, 'motherName'),
                _field('phone', 'Parent phone', _phone, 'parentPhone', type: TextInputType.phone),
                _field('whatsapp', 'WhatsApp', _whatsapp, 'whatsapp', type: TextInputType.phone),
                _field('email', 'Parent email', _email, 'email', type: TextInputType.emailAddress),
                DropdownButtonFormField<int>(
                  key: const Key('add-level'),
                  initialValue: _level,
                  decoration: InputDecoration(labelText: 'Level', errorText: viewModel.fieldError('level')),
                  items: [
                    for (final l in AddStudentViewModel.levels) DropdownMenuItem(value: l.value, child: Text(l.name)),
                  ],
                  onChanged: (l) => setState(() => _level = l),
                ),
                const SizedBox(height: AppSizes.space6),
                if (error != null && error.field == null) ...[
                  RefusalPanel(message: error.message, offers: error.offers),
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
                  child: running && !viewModel.lastWasApprove
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Save for later'),
                ),
                const SizedBox(height: AppSizes.space2),
                const Text(
                  'Save for later keeps the student waiting approval. It still uses one of your student places.',
                  style: AppText.secondary,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
