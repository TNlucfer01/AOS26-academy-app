// AOS26: what the Promote confirm dialog needs (#136), so it opens from the
// Promote tab, from picked rows on Students, and from a results screen.

import '../../../domain/models/promote.dart';
import '../../../utils/command.dart';
import '../../core/command_api_error.dart';

abstract interface class PromoteSource {
  /// The students to promote, as they are now.
  List<PromoteStudent> get ticked;

  /// Promotes [ticked] with a reason.
  Command1<List<Promoted>, String> get promote;

  Refusal? get refusal;

  String? fieldError(String field);
}
