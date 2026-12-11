import 'package:intl/intl.dart';

/// Helper for formatting dates and times in natural Indonesian.
/// Uses explicit Indonesian month and weekday tables so formatting works
/// reliably offline and without requiring async locale initialization.
abstract final class DateFormatter {
  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _weekdaysFull = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static final DateFormat _timeFormat = DateFormat('HH:mm');

  /// Example: `9 Des 2026`
  static String formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_monthsShort[local.month - 1]} ${local.year}';
  }

  /// Example: `9 Desember 2026`
  static String formatDateFull(DateTime date) {
    final local = date.toLocal();
    return '${local.day} ${_monthsFull[local.month - 1]} ${local.year}';
  }

  /// Example: `Rabu, 9 Des 2026`
  static String formatDayDate(DateTime date) {
    final local = date.toLocal();
    final dayName = _weekdaysFull[local.weekday - 1];
    return '$dayName, ${formatDate(local)}';
  }

  /// Example: `19:42 WIB`
  static String formatTime(DateTime date, {String zoneSuffix = 'WIB'}) {
    final local = date.toLocal();
    final time = _timeFormat.format(local);
    return zoneSuffix.isEmpty ? time : '$time $zoneSuffix';
  }

  /// Example: `9 Des 2026, 19:42 WIB` (matches receipt preview design)
  static String formatDateTime(DateTime date, {String zoneSuffix = 'WIB'}) {
    return '${formatDate(date)}, ${formatTime(date, zoneSuffix: zoneSuffix)}';
  }

  static const List<String> monthsShort = _monthsShort;

  /// Example: `Desember 2026`
  static String formatMonthYear(DateTime date) {
    final local = date.toLocal();
    return '${_monthsFull[local.month - 1]} ${local.year}';
  }

  /// Example: `Des 2026`
  static String formatMonthShortYear(DateTime date) {
    final local = date.toLocal();
    return '${_monthsShort[local.month - 1]} ${local.year}';
  }

  /// Returns `Hari Ini`, `Kemarin`, or `9 Des 2026`.
  static String formatRelativeDay(DateTime date, {DateTime? now}) {
    final local = date.toLocal();
    final ref = (now ?? DateTime.now()).toLocal();
    final targetDay = DateTime(local.year, local.month, local.day);
    final today = DateTime(ref.year, ref.month, ref.day);
    final diffDays = today.difference(targetDay).inDays;

    if (diffDays == 0) return 'Hari Ini';
    if (diffDays == 1) return 'Kemarin';
    return formatDate(local);
  }
}
