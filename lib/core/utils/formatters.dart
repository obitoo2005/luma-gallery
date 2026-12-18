import 'package:intl/intl.dart';

/// Human-friendly byte formatting (binary units, matching Android settings).
String formatBytes(int bytes, {int decimals = 1}) {
  if (bytes < 0) return '—';
  if (bytes < 1024) return '$bytes B';
  const List<String> units = <String>['KB', 'MB', 'GB', 'TB'];
  double value = bytes / 1024;
  int unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  return '${value.toStringAsFixed(value >= 100 ? 0 : decimals)} ${units[unit]}';
}

/// Video duration as m:ss or h:mm:ss.
String formatDuration(Duration duration) {
  final int totalSeconds = duration.inSeconds;
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String formatClock(int milliseconds) {
  final int totalSeconds = (milliseconds / 1000).floor().clamp(0, 359999);
  final int hours = totalSeconds ~/ 3600;
  final int minutes = (totalSeconds % 3600) ~/ 60;
  final int seconds = totalSeconds % 60;
  if (hours > 0) {
    return '$hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

/// Day-group label: Today, Yesterday, "March 12" or "March 12, 2024".
String formatDateGroup(DateTime date, {DateTime? now}) {
  final DateTime today = _day(now ?? DateTime.now());
  final DateTime target = _day(date);
  final int diff = today.difference(target).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (target.year == today.year) return DateFormat('MMMM d').format(date);
  return DateFormat('MMMM d, y').format(date);
}

/// Compact month header for the fast-scroll timeline.
String formatMonth(DateTime date) => DateFormat('MMMM y').format(date);

String formatLongDate(DateTime date) =>
    DateFormat('EEEE, MMMM d, y').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('MMM d, y · h:mm a').format(date);

String formatShortDate(DateTime date) => DateFormat('MMM d, y').format(date);

String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

String relativeTime(DateTime date, {DateTime? now}) {
  final Duration diff = (now ?? DateTime.now()).difference(date);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return formatShortDate(date);
}

DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

/// Extension without the leading dot, lowercased.
String fileExtension(String name) {
  final int dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return '';
  return name.substring(dot + 1).toLowerCase();
}

/// Formats a stop like 1/125 s from an EXIF exposure time rational.
String formatExposure(double seconds) {
  if (seconds <= 0) return '—';
  if (seconds >= 1) return '${seconds.toStringAsFixed(seconds == seconds.roundToDouble() ? 0 : 1)} s';
  final int denominator = (1 / seconds).round();
  return '1/$denominator s';
}

String formatAperture(double fNumber) {
  if (fNumber <= 0) return '—';
  final String value = fNumber == fNumber.roundToDouble()
      ? fNumber.toStringAsFixed(0)
      : fNumber.toStringAsFixed(1);
  return 'f/$value';
}

String formatFocalLength(double mm) {
  if (mm <= 0) return '—';
  return mm == mm.roundToDouble()
      ? '${mm.toStringAsFixed(0)} mm'
      : '${mm.toStringAsFixed(1)} mm';
}

/// Makes a safe display name for MediaStore exports.
String sanitizeFileName(String name) {
  final String cleaned = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_').trim();
  return cleaned.isEmpty ? 'Luma' : cleaned;
}

String baseName(String path) {
  final int slash = path.lastIndexOf(RegExp(r'[/\\]'));
  return slash < 0 ? path : path.substring(slash + 1);
}
