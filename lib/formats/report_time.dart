/// Formats a report timestamp as `YYYY-MM-DD  HH:MM` in local time.
///
/// Shared by the saved report list, the report detail/preview screens and the
/// emergency notification list, so every screen shows times the same way.
String formatReportTime(DateTime? dateTime) {
  if (dateTime == null) return '';
  final d = dateTime.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
}
