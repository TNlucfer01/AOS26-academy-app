// AOS26: shared India-time date + time picker that clamps initialDate safely
// for overdue or far-future dates so showDatePicker never asserts.

import 'package:material_ui/material_ui.dart';

import '../../../utils/dates.dart';

/// Opens a date picker followed by a time picker in IST, returning the chosen
/// moment or null if cancelled.
Future<DateTime?> pickIstDateTime(BuildContext context, DateTime initial) async {
  final shown = toIst(initial);
  final shownDay = DateTime(shown.year, shown.month, shown.day);
  final now = toIst(DateTime.now());
  final today = DateTime(now.year, now.month, now.day);
  final lastDay = today.add(const Duration(days: 365));
  // Only today onwards. The picker must open on a day between its first and
  // last, so a passed date opens on today and a far date stretches the last.
  final openOn = shownDay.isBefore(today) ? today : shownDay;
  final day = await showDatePicker(
    context: context,
    initialDate: openOn,
    firstDate: today,
    lastDate: shownDay.isAfter(lastDay) ? shownDay : lastDay,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: shown.hour, minute: shown.minute),
  );
  if (time == null) return null;
  return fromIst(day, time.hour, time.minute);
}
