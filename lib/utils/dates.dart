import '../l10n/tr.dart';

/// Tarih yardımcıları. Veritabanında günler "YYYY-MM-DD" metni olarak tutulur
/// (saat dilimi karmaşası olmasın diye her zaman cihazın YEREL tarihi kullanılır).

String _pad(int n) => n.toString().padLeft(2, '0');

/// DateTime → "2026-11-17" (yerel saat)
String toIsoDate(DateTime d) => '${d.year}-${_pad(d.month)}-${_pad(d.day)}';

/// "2026-11-17" → DateTime (yerel gece yarısı)
DateTime fromIsoDate(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String todayIso() => toIsoDate(DateTime.now());

/// Gün ekler. `Duration(days: n)` yerine bunu kullanırız: yaz saati değişen
/// günlerde 24 saat eklemek bazen aynı günde bırakır; takvim günüyle saymak güvenlidir.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Dart'ta Pazartesi=1 … Pazar=7; biz Pazartesi=0 istiyoruz (Türkiye'de hafta Pazartesi başlar).
int weekdayIndex(DateTime d) => d.weekday - 1;

/// Haftanın Pazartesi günü
DateTime startOfWeek(DateTime d) => addDays(d, -weekdayIndex(d));

/// `month` 0–11 (Ocak = 0), JS sürümüyle aynı kalsın diye.
int daysInMonth(int year, int month) => DateTime(year, month + 2, 0).day;

/// "17 KASIM 2026, SALI" — ana sayfa üst yazısı
String formatOverlineDate(DateTime d) =>
    upperTr('${d.day} ${Tr.months[d.month - 1]} ${d.year}, ${Tr.weekdaysLong[weekdayIndex(d)]}');

/// "16 KASIM · PAZARTESİ" — günlük kartı üst yazısı
String formatCardDate(String iso) {
  final d = fromIsoDate(iso);
  return upperTr('${d.day} ${Tr.months[d.month - 1]} · ${Tr.weekdaysLong[weekdayIndex(d)]}');
}

/// "17 Kasım 2026, Salı" — kayıt ekranındaki tarih seçici
String formatLongDate(String iso) {
  final d = fromIsoDate(iso);
  return '${d.day} ${Tr.months[d.month - 1]} ${d.year}, ${Tr.weekdaysLong[weekdayIndex(d)]}';
}

/// "Kasım 2026" (month 0–11)
String formatMonthYear(int year, int month) => '${Tr.months[month]} $year';

/// "11–17 Kasım 2026" ya da ay değişiyorsa "28 Ekim – 3 Kasım 2026"
String formatRange(DateTime start, DateTime end) {
  if (start.month == end.month && start.year == end.year) {
    return '${start.day}–${end.day} ${Tr.months[end.month - 1]} ${end.year}';
  }
  return '${start.day} ${Tr.months[start.month - 1]} – ${end.day} ${Tr.months[end.month - 1]} ${end.year}';
}

/// Ondalık sayıyı Türkçe biçimde yazar: 4 → "4,0"
String formatDecimal(num n, [int digits = 1]) => n.toStringAsFixed(digits).replaceAll('.', ',');

/// ISO zaman damgası → "17 Kasım 2026, 21.04"
String formatDateTime(String isoTimestamp) {
  final d = DateTime.parse(isoTimestamp).toLocal();
  return '${d.day} ${Tr.months[d.month - 1]} ${d.year}, ${_pad(d.hour)}.${_pad(d.minute)}';
}
