/// Small date helpers for the "Mon, 16 Nov" / "4:00 PM" strings the app shows.
class When {
  static const _wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _mo = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  static String weekday(DateTime d) => _wd[d.weekday - 1];

  /// "16 Nov"
  static String short(DateTime d) => '${d.day} ${_mo[d.month - 1]}';

  /// "Mon, 16 Nov"
  static String label(DateTime d) => '${weekday(d)}, ${short(d)}';

  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// "2:10 PM" for today, "7 Nov" for older days.
  static String chat(DateTime? d) {
    if (d == null) return '';
    if (!sameDay(d, DateTime.now())) return short(d);
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  /// [day] at a "4:00 PM" time, or null if the time is unreadable.
  static DateTime? at(DateTime day, String time) {
    final t = RegExp(r'^(\d{1,2}):(\d{2}) (AM|PM)$').firstMatch(time);
    if (t == null) return null;
    var h = int.parse(t.group(1)!) % 12;
    if (t.group(3) == 'PM') h += 12;
    return DateTime(day.year, day.month, day.day, h, int.parse(t.group(2)!));
  }

  /// True when [day] at [time] is still ahead of now (same-day booking).
  static bool upcoming(DateTime day, String time) {
    final x = at(day, time);
    return x == null || x.isAfter(DateTime.now());
  }

  /// ("Mon, 16 Nov", "2026", "4:00 PM") -> DateTime, or null if unreadable.
  static DateTime? parse(String date, String year, String time) {
    final d = RegExp(r'(\d{1,2}) (\w{3})').firstMatch(date);
    final t = RegExp(r'^(\d{1,2}):(\d{2}) (AM|PM)$').firstMatch(time);
    final y = int.tryParse(year);
    if (d == null || t == null || y == null) return null;
    final month = _mo.indexOf(d.group(2)!) + 1;
    if (month == 0) return null;
    var h = int.parse(t.group(1)!) % 12;
    if (t.group(3) == 'PM') h += 12;
    return DateTime(y, month, int.parse(d.group(1)!), h, int.parse(t.group(2)!));
  }
}
