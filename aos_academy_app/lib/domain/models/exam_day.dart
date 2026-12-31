// AOS26: the exam day list (AD-37, server D-95): while a competition's exam is
// on, where each of the academy's paid students is, slot by slot.

enum ExamDayStatus {
  waiting('waiting'),
  notStarted('not_started'),
  taking('taking'),
  handedIn('handed_in'),
  absent('absent'),

  /// One that a newer server knows and this app doesn't: its words are shown,
  /// and nothing is offered for it.
  unknown('');

  const ExamDayStatus(this.wire);
  final String wire;

  static ExamDayStatus fromWire(String value) =>
      values.firstWhere((s) => s.wire == value, orElse: () => unknown);
}

class ExamDayStudent {
  const ExamDayStudent({
    required this.studentId,
    required this.name,
    required this.status,
    required this.statusWords,
    this.parentPhone,
  });

  final int studentId;
  final String name;
  final ExamDayStatus status;

  /// The server's words: "Not started yet".
  final String statusWords;
  final String? parentPhone;

  /// Their slot is open and they haven't started: time to call.
  bool get needsCall => status == ExamDayStatus.notStarted;
}

class ExamDaySlot {
  const ExamDaySlot({required this.label, required this.open, required this.students});

  final String label;

  /// The slot is running now.
  final bool open;
  final List<ExamDayStudent> students;
}

class ExamDay {
  const ExamDay({required this.slots});

  final List<ExamDaySlot> slots;

  factory ExamDay.fromJson(Map<String, dynamic> json) {
    final day = json['examDay'] as Map<String, dynamic>;
    return ExamDay(
      slots: [
        for (final s in (day['slots'] as List).cast<Map<String, dynamic>>())
          ExamDaySlot(
            label: s['slotLabel'] as String,
            open: s['open'] as bool,
            students: [
              for (final p in (s['students'] as List).cast<Map<String, dynamic>>())
                ExamDayStudent(
                  studentId: (p['studentId'] as num).toInt(),
                  name: p['name'] as String,
                  status: ExamDayStatus.fromWire(p['status'] as String),
                  statusWords: p['statusWords'] as String,
                  parentPhone: p['parentPhone'] as String?,
                ),
            ],
          ),
      ],
    );
  }
}
