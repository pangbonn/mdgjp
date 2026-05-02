import 'package:intl/intl.dart';

const _thaiMonths = [
  '', 'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
  'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
];

const _thaiMonthsFull = [
  '', 'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
  'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม',
];

/// e.g. "12 ม.ค. 68"
String formatThaiDate(DateTime date) {
  final buddhistYear = (date.year + 543) % 100;
  return '${date.day} ${_thaiMonths[date.month]} $buddhistYear';
}

/// e.g. "12 มกราคม 2568"
String formatThaiDateFull(DateTime date) {
  final buddhistYear = date.year + 543;
  return '${date.day} ${_thaiMonthsFull[date.month]} $buddhistYear';
}

/// e.g. "12 ม.ค. – 15 ม.ค. 68"
String formatThaiDateRange(DateTime start, DateTime end) {
  if (start.year == end.year && start.month == end.month) {
    final buddhistYear = (start.year + 543) % 100;
    return '${start.day}–${end.day} ${_thaiMonths[start.month]} $buddhistYear';
  }
  return '${formatThaiDate(start)} – ${formatThaiDate(end)}';
}

/// Parse ISO date string safely
DateTime? parseDate(String? s) {
  if (s == null) return null;
  try { return DateTime.parse(s); } catch (_) { return null; }
}

/// e.g. "2 วัน 1 คืน"
String formatDuration(int days, int nights) => '$days วัน $nights คืน';

/// Relative time e.g. "3 ชั่วโมงที่แล้ว"
String timeAgo(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'เมื่อกี้';
  if (diff.inMinutes < 60) return '${diff.inMinutes} นาทีที่แล้ว';
  if (diff.inHours < 24) return '${diff.inHours} ชั่วโมงที่แล้ว';
  if (diff.inDays < 7) return '${diff.inDays} วันที่แล้ว';
  return formatThaiDate(dt);
}
