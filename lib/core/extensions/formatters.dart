import 'package:intl/intl.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);
final _inrCompact = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
final _dateTime = DateFormat('d MMM, h:mm a');
final _date = DateFormat('d MMM yyyy');
final _time = DateFormat('h:mm a');
final _dayMonth = DateFormat('EEE, d MMM');

extension PaiseFormat on int {
  /// 123456 paise -> ₹1,234.56
  String get inr => _inr.format(this / 100);

  /// Whole-rupee display for dashboards: ₹1,235
  String get inrCompact => _inrCompact.format(this / 100);
}

extension DateFormatting on DateTime {
  String get dateTimeLabel => _dateTime.format(this);
  String get dateLabel => _date.format(this);
  String get timeLabel => _time.format(this);
  String get dayLabel => _dayMonth.format(this);

  /// "5 min ago", "3 h ago", "2 d ago" relative to [now].
  String relativeTo(DateTime now) {
    final d = now.difference(this);
    if (d.isNegative) {
      final f = -d;
      if (f.inDays >= 1) return 'in ${f.inDays} d';
      if (f.inHours >= 1) return 'in ${f.inHours} h';
      return 'in ${f.inMinutes.clamp(1, 59)} min';
    }
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    if (d.inDays < 7) return '${d.inDays} d ago';
    return dateLabel;
  }

  bool isSameDay(DateTime other) => year == other.year && month == other.month && day == other.day;
}

extension StringX on String {
  String get initials {
    final parts = trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
