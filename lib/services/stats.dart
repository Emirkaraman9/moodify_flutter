import '../data/models.dart';
import '../l10n/tr.dart';
import '../utils/dates.dart';

/// İstatistik hesapları. Hepsi "saf fonksiyon": aynı girdiye hep aynı çıktı, veritabanına dokunmaz.
/// Bu yüzden kolay test edilir ve her ekranda güvenle kullanılır (bkz. test/stats_test.dart).
///
/// Dil kuralı: sonuçlar yalnızca sayısal özetlerdir; yorum veya teşhis içermez.

enum Period { week, month, year }

double? average(List<Entry> list) => list.isEmpty ? null : list.fold<int>(0, (sum, e) => sum + e.mood) / list.length;

Map<String, Entry> indexByDate(List<Entry> entries) => {for (final e in entries) e.date: e};

/// Seri: bugünden (bugün henüz kayıt yoksa dünden) geriye doğru kesintisiz kayıtlı gün sayısı.
/// Bugün kaydı yok diye seri sıfırlanmaz; kullanıcıya gün içinde kayıt için zaman tanınır.
int currentStreak(List<Entry> entries, [DateTime? today]) {
  final now = today ?? DateTime.now();
  final dates = entries.map((e) => e.date).toSet();
  var day = dates.contains(toIsoDate(now)) ? now : addDays(now, -1);
  var count = 0;
  while (dates.contains(toIsoDate(day))) {
    count++;
    day = addDays(day, -1);
  }
  return count;
}

class PeriodRange {
  const PeriodRange(this.start, this.end, this.label);
  final DateTime start;
  final DateTime end;
  final String label;
}

/// offset: 0 = içinde bulunulan dönem, -1 = bir önceki …
PeriodRange getPeriodRange(Period period, int offset, [DateTime? today]) {
  final now = today ?? DateTime.now();
  switch (period) {
    case Period.week:
      final start = addDays(startOfWeek(now), offset * 7);
      final end = addDays(start, 6);
      return PeriodRange(start, end, formatRange(start, end));
    case Period.month:
      final start = DateTime(now.year, now.month + offset, 1);
      final end = DateTime(start.year, start.month + 1, 0);
      return PeriodRange(start, end, formatMonthYear(start.year, start.month - 1));
    case Period.year:
      final year = now.year + offset;
      return PeriodRange(DateTime(year, 1, 1), DateTime(year, 12, 31), '$year');
  }
}

List<Entry> entriesInRange(List<Entry> entries, DateTime start, DateTime end) {
  final s = toIsoDate(start);
  final e = toIsoDate(end);
  // "YYYY-MM-DD" metinleri alfabetik sıralanınca tarih sırasıyla aynıdır
  return entries.where((x) => x.date.compareTo(s) >= 0 && x.date.compareTo(e) <= 0).toList();
}

class TrendPoint {
  const TrendPoint(this.label, this.value);
  final String label;

  /// null = o gün kayıt yok
  final double? value;
}

/// Çizgi grafik verisi: hafta → 7 gün, ay → her gün, yıl → 12 aylık ortalama
List<TrendPoint> trendSeries(Period period, PeriodRange range, List<Entry> entries) {
  if (period == Period.year) {
    return List.generate(12, (m) {
      final inMonth = entries.where((e) => fromIsoDate(e.date).month == m + 1).toList();
      return TrendPoint(Tr.monthsShort[m], average(inMonth));
    });
  }
  final byDate = indexByDate(entries);
  final points = <TrendPoint>[];
  for (var d = range.start; !d.isAfter(range.end); d = addDays(d, 1)) {
    // Ay görünümünde her güne etiket yazmak kalabalık olur; 1, 5, 10, 15 … yazılır.
    final showLabel = period == Period.week || d.day == 1 || d.day % 5 == 0;
    points.add(TrendPoint(showLabel ? '${d.day}' : '', byDate[toIsoDate(d)]?.mood.toDouble()));
  }
  return points;
}

/// Haftanın günlerine göre ortalama (Pazartesi = 0)
List<double?> weekdayAverages(List<Entry> entries) =>
    List.generate(7, (i) => average(entries.where((e) => weekdayIndex(fromIsoDate(e.date)) == i).toList()));

/// Her ruh halinden kaç gün var
Map<int, int> moodDistribution(List<Entry> entries) {
  final counts = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
  for (final e in entries) {
    counts[e.mood] = counts[e.mood]! + 1;
  }
  return counts;
}

class TagImpact {
  const TagImpact({required this.tag, required this.diff, required this.avg, required this.count});
  final Tag tag;
  final double diff;
  final double avg;
  final int count;
}

/// Etiket etkisi: etiketin olduğu günlerin ortalaması − dönemin genel ortalaması.
/// Bu bir korelasyondur, neden-sonuç değildir; ekranda da öyle anlatılır.
/// Çok az günde görülen etiketler yanıltıcı olabileceği için `minDays` altı gösterilmez.
List<TagImpact> tagImpact(List<Entry> entries, List<Tag> tags, {int minDays = 2}) {
  final overall = average(entries);
  if (overall == null) return [];
  final result = <TagImpact>[];
  for (final tag in tags) {
    final withTag = entries.where((e) => e.tagIds.contains(tag.id)).toList();
    final avg = average(withTag);
    if (avg != null && withTag.length >= minDays) {
      result.add(TagImpact(tag: tag, avg: avg, count: withTag.length, diff: avg - overall));
    }
  }
  result.sort((a, b) => b.diff.compareTo(a.diff));
  return result;
}

class Pixel {
  const Pixel(this.date, this.mood);
  final String date;
  final int? mood;
}

/// "Year in Pixels": her ay için o ayın günleri ve (varsa) ruh hali
List<List<Pixel>> yearPixels(List<Entry> entries, int year) {
  final byDate = indexByDate(entries);
  return List.generate(12, (m) {
    return List.generate(daysInMonth(year, m), (i) {
      final date = toIsoDate(DateTime(year, m + 1, i + 1));
      return Pixel(date, byDate[date]?.mood);
    });
  });
}

/// Türkçe'de anlam taşımayan sık kelimeler (bağlaç, zamir, edat …)
final _stopwords =
    '''
ve ile bir bu şu o da de ki mi mı mu mü çok daha en gibi için ama fakat ya ne her hiç ben sen biz siz
onlar beni bana benim sana seni senin onu ona onun bizim sizin şey şeyi şeyler var yok olarak oldu olan
olduğu olur olmak oldum kadar sonra önce şimdi bugün bugünün dün yarın biraz bile diye hem ise veya ancak
çünkü eğer hep artık zaten tam bazen göre karşı kendi kendime kendimi neden nasıl niye sadece yine az
gün günü günde gece sabah akşam iki üç bütün tüm böyle şöyle öyle burada orada içinde üzerinde tekrar
etti ettim ettik yaptım yaptık yaptı geldi gittim aldım uzun etmeden yeni'''
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toSet();

class WordCount {
  const WordCount(this.word, this.count);
  final String word;
  final int count;
}

/// En sık geçen kelimeler (tamamen cihazda; hiçbir metin dışarı gönderilmez)
List<WordCount> topWords(List<Entry> entries, {int limit = 12}) {
  final counts = <String, int>{};
  final notLetter = RegExp(r'[^a-zçğıöşüâîû\s]');
  for (final e in entries) {
    final text = lowerTr('${e.title ?? ''} ${e.note ?? ''}').replaceAll(notLetter, ' ');
    for (final word in text.split(RegExp(r'\s+'))) {
      if (word.length < 3 || _stopwords.contains(word)) continue;
      counts[word] = (counts[word] ?? 0) + 1;
    }
  }
  final list = counts.entries.where((e) => e.value >= 2).toList()
    ..sort((a, b) => b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key));
  return list.take(limit).map((e) => WordCount(e.key, e.value)).toList();
}

/// Figma'daki "Kişisel farkındalık" kartı için nötr bir gözlem:
/// ortalaması en yüksek gün (en az 2 kayıt varsa). Yorum değil, sadece sayı.
({String title, String body})? weekdayHighlight(List<Entry> entries) {
  final avgs = weekdayAverages(entries);
  var best = -1;
  for (var i = 0; i < 7; i++) {
    final a = avgs[i];
    final n = entries.where((e) => weekdayIndex(fromIsoDate(e.date)) == i).length;
    if (a != null && n >= 2 && (best == -1 || a > (avgs[best] ?? 0))) best = i;
  }
  if (best == -1) return null;
  final day = Tr.weekdaysLong[best];
  return (title: Tr.stats.highlightTitle(day), body: Tr.stats.highlightBody(day, formatDecimal(avgs[best]!)));
}
