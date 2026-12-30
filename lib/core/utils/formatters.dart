import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final DateFormat _date = DateFormat('dd/MM/yyyy');
  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');

  static String date(DateTime value) => _date.format(value);

  static String dateTime(DateTime value) => _dateTime.format(value);

  static String relative(DateTime value) {
    final diff = DateTime.now().difference(value);
    if (diff.isNegative || diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays == 1) return 'Kemarin';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return date(value);
  }

  static String firstName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Pengguna';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  static String remainingDays(DateTime expireAt) {
    final days = expireAt.difference(DateTime.now()).inDays;
    if (days < 0) return 'sudah kedaluwarsa';
    if (days == 0) return 'berakhir hari ini';
    return '$days hari lagi';
  }

  static DateTime addMonths(DateTime date, int months) {
    final targetMonth = date.month + months;
    final year = date.year + (targetMonth - 1) ~/ 12;
    final month = (targetMonth - 1) % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = date.day > lastDay ? lastDay : date.day;
    return DateTime(year, month, day, date.hour, date.minute, date.second);
  }
}
