import 'package:intl/intl.dart';

final _thbFormat = NumberFormat('#,##0', 'th_TH');
final _thbDecFormat = NumberFormat('#,##0.##', 'th_TH');

String formatThb(num amount, {bool showDecimal = false}) {
  final formatted = showDecimal ? _thbDecFormat.format(amount) : _thbFormat.format(amount);
  return '฿$formatted';
}
