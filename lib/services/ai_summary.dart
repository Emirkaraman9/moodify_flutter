import '../data/models.dart';
import '../l10n/tr.dart';
import '../utils/dates.dart';
import 'stats.dart';

/// AI haftalık özet — ARAYÜZ + MOCK (isteğe bağlı özellik).
///
/// Şu an hiçbir veri cihaz dışına çıkmaz: `MockSummaryProvider` özeti yerel istatistiklerden,
/// sabit ve nötr cümlelerle üretir.
///
/// GÜVENLİK KURALI: API anahtarı ASLA uygulamanın içine (kod, .env, pubspec) yazılmaz.
/// Mobil uygulama paketi açılıp okunabilir; içine konan anahtar herkes tarafından görülebilir.
/// Gerçek bir model bağlanacaksa doğru yol:
///   uygulama → kendi küçük sunucun (anahtar orada, ortam değişkeninde) → model API'si
/// ve kullanıcıdan notlarının gönderileceğine dair AÇIK izin alınması.
///
/// Dil kuralı: özet yalnızca kayıtları tarif eder; teşhis, yorum ya da tavsiye içermez.

enum SummarySource { mock, remote }

class WeeklySummary {
  const WeeklySummary(this.text, this.source);
  final String text;

  /// Özeti kim üretti (arayüzde "Deneme" rozeti için)
  final SummarySource source;
}

/// "abstract class" = sözleşme. Gerçek servis eklenince bu sözleşmeyi uygulayan yeni bir sınıf yazılır.
abstract class SummaryProvider {
  Future<WeeklySummary> summarizeWeek({
    required List<Entry> entries,
    required List<Tag> tags,
    required String rangeLabel,
  });
}

/// Yerel, nötr özet. Model çağrısı yok; ağ yok.
class MockSummaryProvider implements SummaryProvider {
  const MockSummaryProvider();

  @override
  Future<WeeklySummary> summarizeWeek({
    required List<Entry> entries,
    required List<Tag> tags,
    required String rangeLabel,
  }) async {
    if (entries.isEmpty) return WeeklySummary('$rangeLabel için henüz kayıt yok.', SummarySource.mock);

    final avg = average(entries)!;
    final dist = moodDistribution(entries);
    final most = [5, 4, 3, 2, 1].reduce((a, b) => dist[b]! > dist[a]! ? b : a);
    final impact = tagImpact(entries, tags);
    final common = tags.map((t) => (t: t, n: entries.where((e) => e.tagIds.contains(t.id)).length)).toList()
      ..sort((a, b) => b.n.compareTo(a.n));

    final parts = [
      '$rangeLabel arasında ${entries.length} gün kayıt tuttun; ortalaman ${formatDecimal(avg)} / 5.',
      'En sık seçtiğin ruh hali “${Tr.mood(most)}” oldu.',
    ];
    if (common.isNotEmpty && common.first.n > 0) parts.add('En çok işaretlediğin etiket: ${common.first.t.name}.');
    if (impact.isNotEmpty && impact.first.diff > 0.05) {
      parts.add('${impact.first.tag.name} olan günlerin ortalaması biraz daha yüksekti.');
    }
    return WeeklySummary(parts.join(' '), SummarySource.mock);
  }
}

/// Uygulamanın kullandığı sağlayıcı. Gerçek servis eklenince yalnızca bu satır değişir.
const SummaryProvider summaryProvider = MockSummaryProvider();
