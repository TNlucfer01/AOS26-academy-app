// AOS26: dates as the app shows them, in India time (the backend's words use
// the same: "12 Jan 2027").

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "12 Jan 2027", for a moment shown in India time (UTC+05:30).
String formatDay(DateTime moment) {
  final ist = moment.toUtc().add(const Duration(hours: 5, minutes: 30));
  return '${ist.day} ${_months[ist.month - 1]} ${ist.year}';
}
