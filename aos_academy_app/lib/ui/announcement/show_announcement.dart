// AOS26: opens the New announcement sheet (#140), then says how it went.

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/students/students_repository.dart';
import '../../domain/models/promote.dart';
import '../core/ui/owned_viewmodel.dart';
import '../core/ui/snackbar.dart';
import 'view_models/announcement_viewmodel.dart';
import 'widgets/announcement_sheet.dart';

Future<void> showAnnouncement(BuildContext context) async {
  final repository = context.read<StudentsRepository>();
  final sent = await showModalBottomSheet<AnnouncementSent>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => OwnedViewModel<AnnouncementViewModel>(
      create: (_) => AnnouncementViewModel(studentsRepository: repository),
      builder: (vm) => AnnouncementSheet(viewModel: vm),
    ),
  );
  if (sent != null && context.mounted) showMessage(context, announcementSentWords(sent));
}
