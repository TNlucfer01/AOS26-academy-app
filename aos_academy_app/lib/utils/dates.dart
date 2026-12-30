// AOS26: dates as the app shows them, in India time (the backend's words use
// the same: "12 Jan 2027").

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "12 Jan 2027", for a moment shown in India time (UTC+05:30).
String formatDay(DateTime moment) {
  final ist = toIst(moment);
  return '${ist.day} ${_months[ist.month - 1]} ${ist.year}';
}

/// "19 Dec", the day and month in India time (UTC+05:30).
String formatDayMonth(DateTime moment) {
  final ist = toIst(moment);
  return '${ist.day} ${_months[ist.month - 1]}';
}

/// "Dec", the short month name in India time (UTC+05:30).
String formatMonth(DateTime moment) => _months[toIst(moment).month - 1];

/// "18 Dec, 8:00 pm", for a moment shown in India time (UTC+05:30).
String formatDayTime(DateTime moment) {
  final ist = toIst(moment);
  final hour12 = ist.hour % 12 == 0 ? 12 : ist.hour % 12;
  final minute = ist.minute.toString().padLeft(2, '0');
  return '${ist.day} ${_months[ist.month - 1]}, $hour12:$minute ${ist.hour < 12 ? 'am' : 'pm'}';
}

/// "18 Dec, 8 pm", or "18 Dec, 8:30 pm" off the hour: the short line on narrow rows (#114).
String formatDayShortTime(DateTime moment) => formatDayTime(moment).replaceFirst(':00 ', ' ');

/// "8 pm", or "8:30 pm" off the hour.
String formatShortTime(DateTime moment) => formatDayShortTime(moment).split(', ').last;

/// [moment] as India's wall clock (a UTC DateTime whose fields read as IST).
DateTime toIst(DateTime moment) => moment.toUtc().add(const Duration(hours: 5, minutes: 30));

/// The moment India's clock reads [day] at [hour]:[minute].
DateTime fromIst(DateTime day, int hour, int minute) =>
    DateTime.utc(day.year, day.month, day.day, hour, minute).subtract(const Duration(hours: 5, minutes: 30));

/// "8:12" or "0:06" for a duration in seconds.
String formatMinutesSeconds(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final m = safe ~/ 60;
  final s = (safe % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
