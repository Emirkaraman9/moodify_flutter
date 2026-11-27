import '../data/models.dart';
import '../l10n/tr.dart';
import '../utils/dates.dart';
import 'stats.dart';

/// Kişisel öneriler: son 30 günün kayıtlarındaki desenleri bulur ve her birine küçük,
/// günlük hayatta denenebilecek bir fikir ekler. Tamamen cihazda çalışır; hiçbir veri dışarı çıkmaz.
///
/// Nasıl çalışır? Yapay zekâ değil, açıkça yazılmış kurallar:
///   1) Destek   : son günler art arda düşük geçtiyse (≤ 2) nazik bir destek notu
///   2) Etiketler: bir etiketin olduğu günlerin ortalaması genelden belirgin farklıysa (≥ 0,4 puan)
///   3) Gün      : haftanın bir günü belirgin şekilde daha düşük geçiyorsa
///   4) Gidişat  : bu hafta geçen haftaya göre belirgin iyi/kötüyse
///   5) Alışkanlık: düzenli kayıt tutma durumu
///
/// Dil kuralı: Moodify teşhis koymaz. Öneriler "deneyebilirsin", "iyi gelebilir" gibi yumuşak
/// cümlelerdir; eşleşmeleri neden-sonuç gibi anlatmaz, tıbbi tavsiye vermez.

enum InsightKind { support, drain, boost, rhythm, trendUp, trendDown, habit, quiet, start }

class Insight {
  const Insight(this.kind, this.title, this.body);
  final InsightKind kind;

  /// Gözlem (ne gördük)
  final String title;

  /// Öneri (ne deneyebilirsin)
  final String body;

  bool get isSupport => kind == InsightKind.support;
}

/// Öneri üretmek için gereken en az kayıt sayısı (daha azında desenler yanıltıcı olur)
const minEntriesForInsights = 5;

/// Etiket farkı bu kadar puandan küçükse "desen" saymayız (gürültü)
const _tagThreshold = 0.4;
const _trendThreshold = 0.5;

List<Insight> buildInsights(List<Entry> entries, List<Tag> tags, {DateTime? today, bool reminderOn = false}) {
  final now = today ?? DateTime.now();
  final day0 = DateTime(now.year, now.month, now.day);
  final t = Tr.insights;

  if (entries.length < minEntriesForInsights) {
    return [Insight(InsightKind.start, t.startTitle(entries.length, minEntriesForInsights), t.startBody)];
  }

  final last30 = entriesInRange(entries, addDays(day0, -29), day0);
  final thisWeek = entriesInRange(entries, addDays(day0, -6), day0);
  final prevWeek = entriesInRange(entries, addDays(day0, -13), addDays(day0, -7));
  final result = <Insight>[];

  // 1) Destek: en son kayıtlar art arda düşük mü?
  final recentSorted = [...thisWeek]..sort((a, b) => b.date.compareTo(a.date));
  final lowRun = recentSorted.takeWhile((e) => e.mood <= 2).length;
  final weekAvg = average(thisWeek);
  final needsSupport = lowRun >= 3 || (thisWeek.length >= 4 && weekAvg != null && weekAvg <= 2.0);
  if (needsSupport) result.add(Insight(InsightKind.support, t.supportTitle, t.supportBody));

  // 2) Etiketler: önce zorlayanlar (fark edip önlem almak daha faydalı), sonra iyi gelenler
  final impacts = tagImpact(last30, tags, minDays: 3);
  final drains = impacts.where((i) => i.diff <= -_tagThreshold).toList()..sort((a, b) => a.diff.compareTo(b.diff));
  final boosts = impacts.where((i) => i.diff >= _tagThreshold).toList();
  for (final i in drains.take(2)) {
    result.add(Insight(InsightKind.drain, t.drainTitle(i.tag.name, formatDecimal(-i.diff)), t.drainTip(i.tag.name)));
  }
  for (final i in boosts.take(2)) {
    result.add(Insight(InsightKind.boost, t.boostTitle(i.tag.name, formatDecimal(i.diff)), t.boostTip(i.tag.name)));
  }

  // 3) Haftanın en zor günü (o günden en az 2 kayıt olmalı)
  final overall = average(last30);
  if (overall != null) {
    final avgs = weekdayAverages(last30);
    int? low;
    for (var i = 0; i < 7; i++) {
      final a = avgs[i];
      final n = last30.where((e) => weekdayIndex(fromIsoDate(e.date)) == i).length;
      if (a != null && n >= 2 && a <= overall - _trendThreshold && (low == null || a < avgs[low]!)) low = i;
    }
    if (low != null) {
      final day = Tr.weekdaysLong[low];
      result.add(
        Insight(
          InsightKind.rhythm,
          t.rhythmTitle(day, formatDecimal(avgs[low]!), formatDecimal(overall)),
          t.rhythmBody(day),
        ),
      );
    }
  }

  // 4) Bu hafta / geçen hafta (ikisinde de en az 3 kayıt)
  final prevAvg = average(prevWeek);
  if (thisWeek.length >= 3 && prevWeek.length >= 3 && weekAvg != null && prevAvg != null) {
    final diff = weekAvg - prevAvg;
    if (diff >= _trendThreshold) {
      result.add(Insight(InsightKind.trendUp, t.trendUpTitle(formatDecimal(diff)), t.trendUpBody));
    } else if (diff <= -_trendThreshold && !needsSupport) {
      result.add(Insight(InsightKind.trendDown, t.trendDownTitle(formatDecimal(-diff)), t.trendDownBody));
    }
  }

  // 5) Alışkanlık
  final streak = currentStreak(entries, now);
  final last14 = entriesInRange(entries, addDays(day0, -13), day0).length;
  if (streak >= 7) {
    result.add(Insight(InsightKind.habit, t.streakTitle(streak), t.streakBody));
  } else if (last14 < 7) {
    result.add(Insight(InsightKind.habit, t.sparseTitle(last14), reminderOn ? t.sparseBody : t.sparseBodyReminder));
  }

  if (result.isEmpty) result.add(Insight(InsightKind.quiet, t.quietTitle, t.quietBody));
  return result;
}
