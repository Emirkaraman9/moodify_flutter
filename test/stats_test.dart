import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/data/models.dart';
import 'package:moodify/services/ai_summary.dart';
import 'package:moodify/services/demo_data.dart';
import 'package:moodify/services/export_service.dart';
import 'package:moodify/services/stats.dart';
import 'package:moodify/utils/dates.dart';

/// İstatistik fonksiyonları "saf" olduğu için veritabanı ya da ekran olmadan test edilebilir.
/// Çalıştırmak için: flutter test

Entry e(String date, int mood, {List<int> tags = const [], String? note, String? title}) => Entry(
  id: date.hashCode,
  date: date,
  mood: mood,
  note: note,
  title: title,
  createdAt: '${date}T20:00:00.000Z',
  updatedAt: '${date}T20:00:00.000Z',
  tagIds: tags,
);

const tags = [
  Tag(id: 1, name: 'Spor', icon: 'run', color: '#DCE8D3'),
  Tag(id: 2, name: 'Kahve', icon: 'coffee', color: '#F6D8BD'),
];

void main() {
  // 17 Kasım 2026, Salı
  final today = DateTime(2026, 11, 17);

  group('tarih yardımcıları', () {
    test('ISO tarih gidiş-dönüş', () {
      expect(toIsoDate(DateTime(2026, 1, 5)), '2026-01-05');
      expect(fromIsoDate('2026-11-17'), DateTime(2026, 11, 17));
    });

    test('hafta Pazartesi başlar', () {
      expect(weekdayIndex(today), 1); // Salı
      expect(startOfWeek(today), DateTime(2026, 11, 16));
    });

    test('ayın gün sayısı (month 0–11)', () {
      expect(daysInMonth(2026, 1), 28); // Şubat
      expect(daysInMonth(2024, 1), 29); // artık yıl
      expect(daysInMonth(2026, 10), 30); // Kasım
    });

    test('Türkçe biçimler', () {
      expect(formatOverlineDate(today), '17 KASIM 2026, SALI');
      expect(formatCardDate('2026-11-16'), '16 KASIM · PAZARTESİ');
      expect(formatLongDate('2026-11-17'), '17 Kasım 2026, Salı');
      expect(formatRange(DateTime(2026, 11, 16), DateTime(2026, 11, 22)), '16–22 Kasım 2026');
      expect(formatRange(DateTime(2026, 10, 26), DateTime(2026, 11, 1)), '26 Ekim – 1 Kasım 2026');
      expect(formatDecimal(4), '4,0');
    });
  });

  group('istatistikler', () {
    test('ortalama', () {
      expect(average([]), isNull);
      expect(average([e('2026-11-16', 4), e('2026-11-17', 5)]), 4.5);
    });

    test('seri: bugün kayıt yoksa dünden sayar', () {
      final list = [e('2026-11-14', 3), e('2026-11-15', 3), e('2026-11-16', 4)];
      expect(currentStreak(list, today), 3);
      expect(currentStreak([...list, e('2026-11-17', 5)], today), 4);
      expect(currentStreak([e('2026-11-10', 3)], today), 0);
    });

    test('dönem aralıkları', () {
      final w = getPeriodRange(Period.week, 0, today);
      expect(w.start, DateTime(2026, 11, 16));
      expect(w.end, DateTime(2026, 11, 22));
      final m = getPeriodRange(Period.month, -1, today);
      expect(m.label, 'Ekim 2026');
      expect(m.end, DateTime(2026, 10, 31));
      // Ocak'tan bir ay geri → bir önceki yılın Aralık'ı
      expect(getPeriodRange(Period.month, -1, DateTime(2026, 1, 10)).label, 'Aralık 2025');
      expect(getPeriodRange(Period.year, 0, today).label, '2026');
    });

    test('trend serisi: hafta 7 nokta, boş günler null', () {
      final range = getPeriodRange(Period.week, 0, today);
      final points = trendSeries(Period.week, range, [e('2026-11-16', 4)]);
      expect(points.length, 7);
      expect(points.first.value, 4);
      expect(points[1].value, isNull);
      expect(trendSeries(Period.year, getPeriodRange(Period.year, 0, today), []).length, 12);
    });

    test('dağılım ve gün ortalamaları', () {
      final list = [e('2026-11-16', 4), e('2026-11-17', 4), e('2026-11-18', 2)];
      expect(moodDistribution(list), {1: 0, 2: 1, 3: 0, 4: 2, 5: 0});
      final wd = weekdayAverages(list);
      expect(wd[0], 4); // Pazartesi
      expect(wd[2], 2); // Çarşamba
      expect(wd[6], isNull);
    });

    test('etiket etkisi: en az 2 gün, büyükten küçüğe', () {
      final list = [
        e('2026-11-10', 5, tags: [1]),
        e('2026-11-11', 5, tags: [1, 2]),
        e('2026-11-12', 2, tags: [2]),
        e('2026-11-13', 2),
      ];
      final impact = tagImpact(list, tags);
      expect(impact.map((i) => i.tag.name), ['Spor', 'Kahve']);
      expect(impact.first.diff, closeTo(1.5, 1e-9)); // 5 − 3,5
    });

    test('sık kelimeler: Türkçe küçük harf, bağlaçlar atılır', () {
      final list = [
        e('2026-11-10', 4, note: 'Parkta YÜRÜYÜŞ yaptım ve kahve içtim'),
        e('2026-11-11', 4, note: 'Yürüyüş çok iyi geldi, kahve de'),
      ];
      final words = topWords(list).map((w) => w.word).toList();
      expect(words, containsAll(['yürüyüş', 'kahve']));
      expect(words, isNot(contains('ve')));
    });

    test('yıl pikselleri 12 ay, Şubat 28 gün', () {
      final px = yearPixels([e('2026-02-03', 5)], 2026);
      expect(px.length, 12);
      expect(px[1].length, 28);
      expect(px[1][2].mood, 5);
    });
  });

  group('demo veri', () {
    test('sabit seed → her seferinde aynı veri, bugün boş', () {
      final a = generateDemoEntries(tags, today: today);
      final b = generateDemoEntries(tags, today: today);
      expect(a.length, b.length);
      expect(a.map((x) => '${x.date}${x.mood}'), b.map((x) => '${x.date}${x.mood}'));
      expect(a.any((x) => x.date == '2026-11-17'), isFalse);
      expect(a.length, inInclusiveRange(45, 59)); // ~%10 gün atlanır
      expect(a.every((x) => x.mood >= 1 && x.mood <= 5), isTrue);
    });
  });

  group('dışa aktarma', () {
    test('CSV: BOM, başlık ve tırnaklı hücre', () {
      final csv = buildCsv([
        e('2026-11-17', 4, note: 'Merhaba, "dünya"', tags: [1]),
      ], tags);
      expect(csv.codeUnitAt(0), 0xFEFF); // Excel için BOM
      expect(csv.substring(1).startsWith('tarih,ruh_hali'), isTrue);
      expect(csv, contains('"Merhaba, ""dünya"""'));
      expect(csv, contains('Spor'));
    });

    test('JSON: ruh hali adı ve etiket adları', () {
      final json = buildJson([
        e('2026-11-17', 5, tags: [2]),
      ], tags);
      expect(json, contains('"moodLabel": "Harika"'));
      expect(json, contains('"Kahve"'));
    });
  });

  test('haftalık özet (mock) nötr ve sayısal', () async {
    final s = await summaryProvider.summarizeWeek(
      entries: [
        e('2026-11-16', 4, tags: [1]),
        e('2026-11-17', 4, tags: [1]),
      ],
      tags: tags,
      rangeLabel: '16–22 Kasım 2026',
    );
    expect(s.source, SummarySource.mock);
    expect(s.text, contains('2 gün kayıt'));
    expect(s.text, contains('“İyi”'));
  });
}
