// AOS26: New announcement (#140): one text for all families or one level's.

import 'package:flutter/foundation.dart';

import '../../../data/repositories/students/students_repository.dart';
import '../../../domain/models/level.dart';
import '../../../domain/models/promote.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';
import '../../core/command_api_error.dart';

class AnnouncementViewModel extends ChangeNotifier {
  AnnouncementViewModel({required StudentsRepository studentsRepository}) : _students = studentsRepository {
    send = Command0<AnnouncementSent>(_send);
  }

  final StudentsRepository _students;

  /// The server's limit. Dart and the server count a text's length the same way.
  static const maxLength = 500;

  late final Command0<AnnouncementSent> send;

  String _text = '';
  int? _level;

  /// Who it goes to: null for all families, else one level's.
  int? get level => _level;

  /// Below zero when the text is too long.
  int get charactersLeft => maxLength - _text.length;

  bool get canSend => _text.isNotEmpty && charactersLeft >= 0 && !send.running;

  List<({int? value, String name})> get audiences => [
        (value: null, name: 'All families'),
        for (final l in allLevels) (value: l, name: levelNameOf(l)),
      ];

  String get sendWords => _level == null ? 'Send to all families' : 'Send to ${levelNameOf(_level!)}';

  Refusal? get refusal => send.refusal;

  String? fieldError(String field) => send.fieldError(field);

  void write(String text) {
    _text = text.trim();
    notifyListeners();
  }

  void chooseLevel(int? level) {
    _level = level;
    notifyListeners();
  }

  Future<Result<AnnouncementSent>> _send() => _students.sendAnnouncement(_text, level: _level);

  @override
  void dispose() {
    send.dispose();
    super.dispose();
  }
}
