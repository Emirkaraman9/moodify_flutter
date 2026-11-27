import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/data/models.dart';
import 'package:moodify/services/demo_data.dart';
import 'package:moodify/services/insights.dart';
import 'package:moodify/utils/dates.dart';

/// Öneri kuralları: her senaryoda doğru öneri çıkıyor mu, yanlış alarm vermiyor mu?
void main() {
  // 17 Kasım 2026, Salı
  final today = DateTime(2026, 11, 17);

  const tags = [
    Tag(id: 1, name: 'Spor', icon: 'run', color: '#DCE8D3'),
    Tag(id: 2, name: 'Ekran süresi fazla', icon: 'phone', color: '#F0D6DE'),
    Tag(id: 3, name: 'Resim', icon: 'x', color: '#000000'), // kullanıcının eklediği etiket
  ];

  /// `daysAgo` gün önceki kayıt
  Entry e(int daysAgo, int mood, [List<int> tagIds = const []]) {
    final d = toIsoDate(addDays(today, -daysAgo));
    return Entry(id: daysAgo, date: d, mood: mood, createdAt: d, updatedAt: d, tagIds: tagIds);
  }

  List<InsightKind> kinds(List<Insight> list) => list.map((i) => i.kind).toList();

  test('5 günden az kayıtta sadece "hazırlanıyor" kartı', () {
    final r = buildInsights([e(0, 4), e(1, 3)], tags, today: today);
    expect(kinds(r), [InsightKind.start]);
    expect(r.single.title, contains('2 / 5'));
  });

  test('son 3 gün art arda düşükse destek notu en başta gelir', () {
    final list = [for (var i = 3; i < 10; i++) e(i, 4), e(0, 2), e(1, 1), e(2, 2)];
    final r = buildInsights(list, tags, today: today);
    expect(r.first.kind, InsightKind.support);
    expect(r.first.body, contains('112'));
    // Destek varken ayrıca "bu hafta daha düşük" denmez (aynı şeyi iki kez söylemeyelim)
    expect(kinds(r), isNot(contains(InsightKind.trendDown)));
  });

  test('tek bir düşük gün destek notu çıkarmaz', () {
    final list = [for (var i = 1; i < 10; i++) e(i, 4), e(0, 1)];
    expect(kinds(buildInsights(list, tags, today: today)), isNot(contains(InsightKind.support)));
  });

  test('iyi gelen ve zorlayan etiketleri bulur, etikete özel öneri verir', () {
    final list = [
      for (var i = 0; i < 20; i++)
        if (i % 4 == 0)
          e(i, 5, [1]) // spor günleri yüksek
        else if (i % 4 == 1)
          e(i, 2, [2]) // ekran süresi fazla günleri düşük
        else
          e(i, 3),
    ];
    final r = buildInsights(list, tags, today: today);
    final boost = r.firstWhere((i) => i.kind == InsightKind.boost);
    final drain = r.firstWhere((i) => i.kind == InsightKind.drain);
    expect(boost.title, contains('Spor'));
    expect(boost.body, contains('yürüyüş'));
    expect(drain.title, contains('Ekran süresi fazla'));
    expect(drain.body, contains('ekran süresi sınırı'));
    // Zorlayanlar iyi gelenlerden önce gösterilir
    expect(r.indexOf(drain), lessThan(r.indexOf(boost)));
  });

  test('kullanıcının kendi etiketine genel bir öneri cümlesi verilir', () {
    final list = [
      for (var i = 0; i < 12; i++) i.isEven ? e(i, 5, [3]) : e(i, 3),
    ];
    final boost = buildInsights(list, tags, today: today).firstWhere((i) => i.kind == InsightKind.boost);
    expect(boost.body, contains('“Resim” sana iyi geliyor gibi'));
  });

  test('bu hafta geçen haftadan belirgin iyiyse olumlu gidişat', () {
    final list = [for (var i = 0; i < 7; i++) e(i, 4), for (var i = 7; i < 14; i++) e(i, 3)];
    final r = buildInsights(list, tags, today: today);
    expect(kinds(r), contains(InsightKind.trendUp));
    expect(kinds(r), contains(InsightKind.habit)); // 14 günlük seri
  });

  test('desen yoksa "şimdilik belirgin bir desen yok"', () {
    // gün aşırı kayıt (seri yok ama 14 günde 7 kayıt → seyrek de değil), hep aynı ruh hali
    final list = [for (var i = 1; i < 30; i += 2) e(i, 3)];
    expect(kinds(buildInsights(list, tags, today: today)), [InsightKind.quiet]);
  });

  test('seyrek kayıtta hatırlatıcı kapalıysa hatırlatıcıyı önerir', () {
    final list = [e(1, 3), e(5, 3), e(9, 3), e(20, 3), e(25, 3)];
    final off = buildInsights(list, tags, today: today).last;
    final on = buildInsights(list, tags, today: today, reminderOn: true).last;
    expect(off.kind, InsightKind.habit);
    expect(off.body, contains('hatırlatıcı'));
    expect(on.body, isNot(contains('hatırlatıcı')));
  });

  test('demo verisinde çökmez ve en az bir etiket önerisi bulur', () {
    final demoTags = [
      for (final (i, n) in [
        'Uyku iyi',
        'Uyku kötü',
        'Spor',
        'Okul/İş',
        'Arkadaşlar',
        'Aile',
        'Kahve',
        'Dışarı çıktım',
        'Ekran süresi fazla',
      ].indexed)
        Tag(id: i + 1, name: n, icon: 'x', color: '#000000'),
    ];
    final demo = generateDemoEntries(demoTags, days: 60);
    final list = [
      for (final (i, d) in demo.indexed)
        Entry(id: i, date: d.date, mood: d.mood, createdAt: d.date, updatedAt: d.date, tagIds: d.tagIds),
    ];
    final r = buildInsights(list, demoTags);
    expect(r, isNotEmpty);
    expect(r.any((i) => i.kind == InsightKind.boost || i.kind == InsightKind.drain), isTrue);
  });
}
