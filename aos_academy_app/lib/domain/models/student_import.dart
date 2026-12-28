// AOS26: adding many students from an Excel file (#199), and approving many at
// once (#200). The server reads the file and words every reason (D-74, D-90);
// the app only shows them.

import 'dart:typed_data';

import 'delivery.dart';
import 'student.dart';

/// A file the academy chose on this phone.
typedef PickedFile = ({String name, Uint8List bytes});

/// The biggest file the server reads.
const maxImportBytes = 1024 * 1024;

/// A row with mistakes, which is not added.
class RowToFix {
  const RowToFix({required this.row, required this.name, required this.reasons});

  /// The row number Excel shows.
  final int row;

  /// '' when the name itself is missing.
  final String name;
  final List<String> reasons;

  /// "Row 3 · Gita", or "Row 3" without a name.
  String get title => rowTitle(row, name);

  factory RowToFix.fromJson(Map<String, dynamic> json) => RowToFix(
        row: (json['row'] as num).toInt(),
        name: json['name'] as String? ?? '',
        reasons: ((json['reasons'] as List?) ?? const []).cast<String>(),
      );
}

/// A row left out because the student is already there.
class SkippedRow {
  const SkippedRow({required this.row, required this.name, required this.reason});

  final int row;
  final String name;
  final String reason;

  String get title => rowTitle(row, name);

  factory SkippedRow.fromJson(Map<String, dynamic> json) => SkippedRow(
        row: (json['row'] as num).toInt(),
        name: json['name'] as String? ?? '',
        reason: json['reason'] as String,
      );
}

String rowTitle(int row, String name) => name.isEmpty ? 'Row $row' : 'Row $row · $name';

List<RowToFix> _toFix(Map<String, dynamic> json) => [
      for (final r in ((json['toFix'] as List?) ?? const []).cast<Map<String, dynamic>>()) RowToFix.fromJson(r),
    ];

List<SkippedRow> _skipped(Map<String, dynamic> json) => [
      for (final r in ((json['skipped'] as List?) ?? const []).cast<Map<String, dynamic>>()) SkippedRow.fromJson(r),
    ];

/// What a file would add. Nothing is saved yet.
class ImportCheck {
  const ImportCheck({required this.ready, required this.toFix, required this.skipped, this.refusal});

  /// How many students are ready to add.
  final int ready;
  final List<RowToFix> toFix;
  final List<SkippedRow> skipped;

  /// Why they can't be added now, with the ways out: too few student places,
  /// or an ended plan.
  final ({String message, List<String> offers})? refusal;

  factory ImportCheck.fromJson(Map<String, dynamic> json) => ImportCheck(
        ready: (json['ready'] as List).length,
        toFix: _toFix(json),
        skipped: _skipped(json),
        refusal: switch (json['refusal']) {
          final Map<String, dynamic> r => (
              message: r['message'] as String,
              offers: ((r['offers'] as List?) ?? const []).cast<String>(),
            ),
          _ => null,
        },
      );
}

/// The students an import added, all Waiting approval, and the rows it left out.
class ImportResult {
  const ImportResult({required this.added, required this.toFix, required this.skipped});

  final List<Student> added;
  final List<RowToFix> toFix;
  final List<SkippedRow> skipped;

  factory ImportResult.fromJson(Map<String, dynamic> json) => ImportResult(
        added: [for (final s in (json['added'] as List).cast<Map<String, dynamic>>()) Student.fromJson(s)],
        toFix: _toFix(json),
        skipped: _skipped(json),
      );
}

/// How approving one of several students went (#200).
class ApprovedStudent {
  const ApprovedStudent({required this.id, required this.approved, this.sentTo = const [], this.message, this.offers = const []});

  final int id;

  /// Has a login: approved now, or already before this call.
  final bool approved;

  /// Where the login was sent and how it went.
  final List<Delivery> sentTo;

  /// The server's reason when not approved.
  final String? message;
  final List<String> offers;

  factory ApprovedStudent.fromJson(Map<String, dynamic> json) {
    if (json['ok'] == true) {
      return ApprovedStudent(id: (json['id'] as num).toInt(), approved: true, sentTo: StudentLogin.sentFromJson(json['sent']));
    }
    return ApprovedStudent(
      id: (json['id'] as num).toInt(),
      // A call whose answer was lost is asked again: the student has the login.
      approved: json['code'] == 'ALREADY_APPROVED',
      message: json['message'] as String?,
      offers: ((json['offers'] as List?) ?? const []).cast<String>(),
    );
  }
}
