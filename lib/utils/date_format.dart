const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// 2 Dec 2026
String formatDate(DateTime date) {
  final local = date.toLocal();
  return '${local.day} ${_months[local.month - 1]} ${local.year}';
}

/// Wed, 2 Dec 2026
String formatDay(DateTime date) =>
    '${_weekdays[date.toLocal().weekday - 1]}, ${formatDate(date)}';

/// 2 Dec 2026, 14:05
String formatDateTime(DateTime date) {
  final local = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${formatDate(local)}, ${two(local.hour)}:${two(local.minute)}';
}

/// "3 days ago", like Django's timesince on the website.
String timeAgo(DateTime date, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(date);
  String plural(int n, String unit) => '$n $unit${n == 1 ? '' : 's'} ago';
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inHours < 1) return plural(diff.inMinutes, 'minute');
  if (diff.inDays < 1) return plural(diff.inHours, 'hour');
  if (diff.inDays < 30) return plural(diff.inDays, 'day');
  if (diff.inDays < 365) return plural(diff.inDays ~/ 30, 'month');
  return plural(diff.inDays ~/ 365, 'year');
}

/// 2026-12-02, the format Django's DateField expects.
String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
