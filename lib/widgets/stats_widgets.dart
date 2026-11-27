import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../services/ai_summary.dart';
import '../services/stats.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'mood.dart';
import 'ui/ui.dart';

/// Figma "Haftalık özet": büyük ortalama + kaydedilen gün sayısı, açık mor kart.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.average, required this.averageLabel, required this.days});

  final String average;
  final String averageLabel;
  final int days;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget half(Widget child, String semantic) => Expanded(
      child: Semantics(
        label: semantic,
        excludeSemantics: true,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12), child: child),
      ),
    );

    return Container(
      constraints: const BoxConstraints(minHeight: 100),
      decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(Radii.card)),
      child: Row(
        children: [
          half(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FittedBox: dar ekranda büyük sayı taşmasın, gerekirse biraz küçülsün
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      AppText(average, variant: TextVariant.stat),
                      const SizedBox(width: 10),
                      AppText(Tr.stats.outOf, variant: TextVariant.body, color: c.textMuted),
                    ],
                  ),
                ),
                AppText(averageLabel, variant: TextVariant.caption, color: c.textMuted),
              ],
            ),
            '$averageLabel: $average ${Tr.stats.outOf}',
          ),
          Container(width: 1, height: 56, color: c.primaryDivider),
          half(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText('$days', variant: TextVariant.stat),
                AppText(Tr.stats.loggedDays, variant: TextVariant.caption, color: c.textMuted),
              ],
            ),
            '$days ${Tr.stats.loggedDays}',
          ),
        ],
      ),
    );
  }
}

/// Kart başlığı + açıklama (istatistik kartlarında ortak)
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, [this.hint]);

  final String title;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: AppText(title, variant: TextVariant.heading)),
        if (hint != null) ...[
          const SizedBox(height: 4),
          AppText(hint!, variant: TextVariant.caption, color: context.colors.textMuted),
        ],
      ],
    );
  }
}

/// Figma "Ruh halinin ritmi": 1–5 arası çizgi grafik.
/// Kayıt olmayan günler boş bırakılır; çizgi, kayıtlı günler arasında birleşir.
class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.points, required this.rangeLabel, required this.averageLabel});

  final List<TrendPoint> points;
  final String rangeLabel;
  final String averageLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dense = points.length > 12;
    // Kaydı olan noktalar; x = gün sırası, y = ruh hali
    final spots = [
      for (var i = 0; i < points.length; i++)
        if (points[i].value != null) FlSpot(i.toDouble(), points[i].value!),
    ];
    final axisStyle = TextVariant.micro.style.copyWith(color: c.textMuted);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(Tr.stats.trendTitle),
          const SizedBox(height: 6),
          AppText(rangeLabel, variant: TextVariant.labelSm, color: c.textMuted, style: regular),
          const SizedBox(height: 18),
          Semantics(
            label: Tr.stats.chartA11y(rangeLabel, averageLabel),
            excludeSemantics: true,
            child: SizedBox(
              height: 140,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (points.length - 1).toDouble().clamp(1, double.infinity),
                  minY: 1,
                  maxY: 5,
                  lineTouchData: const LineTouchData(enabled: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 2,
                    getDrawingHorizontalLine: (_) => FlLine(color: c.divider, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 2,
                        reservedSize: 22,
                        getTitlesWidget: (v, _) => Text('${v.toInt()}', style: axisStyle),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 22,
                        getTitlesWidget: (v, meta) {
                          final i = v.toInt();
                          if (i < 0 || i >= points.length || v != i.toDouble()) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(points[i].label, style: axisStyle),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      curveSmoothness: 0.25,
                      preventCurveOverShooting: true,
                      color: c.primary,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        getDotPainter: (spot, _, _, _) =>
                            FlDotCirclePainter(radius: dense ? 2.5 : 4, color: c.primary, strokeWidth: 0),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [c.primarySoft.withValues(alpha: 0.95), c.primarySoft.withValues(alpha: 0.5)],
                        ),
                      ),
                    ),
                  ],
                ),
                duration: const Duration(milliseconds: 600),
              ),
            ),
          ),
          const SizedBox(height: 6),
          AppText(Tr.stats.trendLegend, variant: TextVariant.micro, color: c.textMuted),
        ],
      ),
    );
  }
}

/// Haftanın günlerine göre ortalama ruh hali (bar grafik).
/// Her çubuk, ortalamasına en yakın ruh halinin rengini alır; üstünde ortalama yazar.
class WeekdayChart extends StatelessWidget {
  const WeekdayChart({super.key, required this.averages});

  final List<double?> averages;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final axisStyle = TextVariant.micro.style.copyWith(color: c.textMuted);
    final a11y = [
      for (var i = 0; i < 7; i++) '${Tr.weekdaysLong[i]} ${averages[i] != null ? formatDecimal(averages[i]!) : '–'}',
    ].join(', ');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(Tr.stats.weekdayTitle, Tr.stats.weekdayHint),
          const SizedBox(height: 16),
          Semantics(
            label: a11y,
            excludeSemantics: true,
            child: SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  maxY: 5,
                  minY: 0,
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  barTouchData: BarTouchData(
                    enabled: false,
                    // Dokunmadan da her çubuğun üstünde ortalama yazsın
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => Colors.transparent,
                      tooltipPadding: EdgeInsets.zero,
                      tooltipMargin: 4,
                      getTooltipItem: (group, _, rod, _) {
                        final avg = averages[group.x];
                        return BarTooltipItem(avg != null ? formatDecimal(avg) : '–', axisStyle);
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(Tr.weekdaysMid[v.toInt()], style: axisStyle),
                        ),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < 7; i++)
                      BarChartGroupData(
                        x: i,
                        showingTooltipIndicators: const [0],
                        barRods: [
                          BarChartRodData(
                            // Kayıt olmayan güne küçük boş bir çubuk (sıfır yükseklik görünmez olurdu)
                            toY: averages[i] ?? 0.15,
                            width: 22,
                            borderRadius: BorderRadius.circular(8),
                            color: averages[i] != null ? moodColors[averages[i]!.round()] : c.emptySlot,
                          ),
                        ],
                      ),
                  ],
                ),
                duration: const Duration(milliseconds: 500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Duygu dağılımı: halka (donut) grafik + açıklama listesi.
/// Figma'daki "3 iyi · 2 harika · 1 düşük" özeti de en altta.
class MoodDonut extends StatelessWidget {
  const MoodDonut({super.key, required this.distribution});

  final Map<int, int> distribution;

  static const _order = [5, 4, 3, 2, 1];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Küçük telefonlarda halka biraz küçülsün ki açıklama listesine yer kalsın
    final donut = MediaQuery.sizeOf(context).width < 380 ? 108.0 : 124.0;
    final total = _order.fold<int>(0, (s, m) => s + distribution[m]!);
    final present = _order.where((m) => distribution[m]! > 0).toList();
    final summary = ([...present]..sort((a, b) => distribution[b]!.compareTo(distribution[a]!)))
        .map((m) => '${distribution[m]} ${lowerTr(Tr.mood(m))}')
        .join('   ·   ');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(Tr.stats.distributionTitle),
          const SizedBox(height: 16),
          Semantics(
            label: '${Tr.stats.distributionTitle}: $summary',
            excludeSemantics: true,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: donut,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          centerSpaceRadius: donut * 0.34, // Figma: 124 px halkada 42 px boşluk
                          sectionsSpace: 2,
                          startDegreeOffset: -90,
                          sections: [
                            for (final m in present)
                              PieChartSectionData(
                                value: distribution[m]!.toDouble(),
                                color: moodColors[m],
                                radius: donut * 0.16,
                                showTitle: false,
                              ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 500),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppText(
                            '$total',
                            variant: TextVariant.stat,
                            style: const TextStyle(fontSize: 26, height: 30 / 26),
                          ),
                          AppText(Tr.stats.distributionTotal, variant: TextVariant.micro, color: c.textMuted),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    children: [
                      for (final m in _order)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(color: moodColors[m], shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: AppText(Tr.mood(m), variant: TextVariant.label, maxLines: 1)),
                              // Dar ekran + büyük yazıda sayı taşmasın, gerekirse küçülsün
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerRight,
                                  child: AppText(
                                    '${distribution[m]} · %${total == 0 ? 0 : (distribution[m]! / total * 100).round()}',
                                    variant: TextVariant.label,
                                    color: c.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppText(summary, variant: TextVariant.label, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

/// Etiket etkisi: her etiketin olduğu günlerin ortalaması, dönem ortalamasından ne kadar farklı.
/// Ortadan sağa uzanan çubuk = yukarıda, sola = aşağıda. Sıralı liste (en yüksekten en düşüğe).
/// Bu bir eşleşmedir, neden-sonuç değildir; kartta açıkça yazar.
class TagImpactList extends StatelessWidget {
  const TagImpactList({super.key, required this.items});

  final List<TagImpact> items;

  /// Farkın çubukta gösterilecek en büyük değeri (±1,5 puan tam genişlik)
  static const _scale = 1.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(Tr.stats.tagImpactTitle, Tr.stats.tagImpactHint),
          const SizedBox(height: 14),
          if (items.isEmpty)
            AppText(Tr.stats.tagImpactEmpty, variant: TextVariant.bodySm, color: c.textMuted)
          else
            for (final it in items)
              Builder(
                builder: (context) {
                  final half = (it.diff.abs() / _scale).clamp(0.0, 1.0) / 2; // 0 … 0.5 (çubuğun yarısı)
                  final sign = it.diff > 0.005 ? '+' : (it.diff < -0.005 ? '−' : '±');
                  final value = '$sign${formatDecimal(it.diff.abs())}';
                  final up = it.diff >= 0;
                  return Semantics(
                    label: '${it.tag.name}: $value, ${Tr.stats.tagDays(it.count)}',
                    excludeSemantics: true,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 112,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppText(it.tag.name, variant: TextVariant.label, maxLines: 1),
                                AppText(Tr.stats.tagDays(it.count), variant: TextVariant.micro, color: c.textMuted),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, box) {
                                final w = box.maxWidth;
                                return Container(
                                  height: 8,
                                  decoration: BoxDecoration(color: c.divider, borderRadius: BorderRadius.circular(4)),
                                  child: Stack(
                                    children: [
                                      Positioned(
                                        left: w / 2,
                                        top: 0,
                                        bottom: 0,
                                        child: Container(width: 1, color: c.border),
                                      ),
                                      Positioned(
                                        left: up ? w / 2 : w * (0.5 - half),
                                        top: 0,
                                        bottom: 0,
                                        child: Container(
                                          width: w * half,
                                          decoration: BoxDecoration(
                                            color: up ? c.primary : c.primaryBorder,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 42,
                            child: AppText(
                              value,
                              variant: TextVariant.bodyStrong,
                              color: up ? c.primary : c.textMuted,
                              align: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }
}

/// En sık bahsedilen konular: notlardaki kelimeler, Türkçe bağlaç/zamir gibi
/// anlamsız kelimeler çıkarılarak sayılır. Analiz tamamen cihazda yapılır.
class TopWords extends StatelessWidget {
  const TopWords({super.key, required this.words});

  final List<WordCount> words;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(Tr.stats.wordsTitle, Tr.stats.wordsHint),
          const SizedBox(height: 14),
          if (words.isEmpty)
            AppText(Tr.stats.wordsEmpty, variant: TextVariant.bodySm, color: context.colors.textMuted)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < words.length; i++)
                  TagChip(label: words[i].word, count: words[i].count, selected: i < 3),
              ],
            ),
        ],
      ),
    );
  }
}

/// Figma "Kişisel farkındalık" kartı: yeşilimsi zemin + yıldız ikonu.
/// Yalnızca sayısal gözlem gösterir, yorum yapmaz.
class InsightCard extends StatelessWidget {
  const InsightCard({super.key, required this.title, required this.body, this.badge});

  final String title;
  final String body;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      color: c.insight,
      radius: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(AppIcons.sparkle, color: c.insightInk),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: AppText(title, variant: TextVariant.bodyStrong)),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      AppText(upperTr(badge!), variant: TextVariant.overlineSm, color: c.insightInk),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                AppText(body, variant: TextVariant.caption, color: c.textMuted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Haftalık özet kartı. Şimdilik yerel "mock" özet; "Deneme" rozetiyle gösterilir.
///
/// `FutureBuilder`: özet bir `Future` (ileride internetten gelebilir); hazır olunca kart çizilir.
class WeeklySummaryCard extends StatefulWidget {
  const WeeklySummaryCard({super.key, required this.entries, required this.tags, required this.rangeLabel});

  final List<Entry> entries;
  final List<Tag> tags;
  final String rangeLabel;

  @override
  State<WeeklySummaryCard> createState() => _WeeklySummaryCardState();
}

class _WeeklySummaryCardState extends State<WeeklySummaryCard> {
  late Future<WeeklySummary> _future = _load();

  Future<WeeklySummary> _load() =>
      summaryProvider.summarizeWeek(entries: widget.entries, tags: widget.tags, rangeLabel: widget.rangeLabel);

  @override
  void didUpdateWidget(WeeklySummaryCard old) {
    super.didUpdateWidget(old);
    // Hafta ya da kayıtlar değişince özeti yeniden hesapla
    if (old.entries != widget.entries || old.rangeLabel != widget.rangeLabel) _future = _load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WeeklySummary>(
      future: _future,
      builder: (context, snap) {
        final s = snap.data;
        if (s == null) return const SizedBox.shrink();
        return InsightCard(
          title: Tr.stats.summaryTitle,
          body: s.text,
          badge: s.source == SummarySource.mock ? Tr.stats.summaryBadge : null,
        );
      },
    );
  }
}

/// "Year in Pixels": her satır bir ay, her kare bir gün. Kare rengi = o günün ruh hali.
/// Kayıtlı kareye dokununca o günün detayı açılır.
class YearPixels extends StatelessWidget {
  const YearPixels({super.key, required this.entries, required this.year});

  final List<Entry> entries;
  final int year;

  static const _labelW = 14.0;
  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final months = yearPixels(entries, year);
    final today = todayIso();
    final idByDate = {for (final e in entries) e.date: e.id};
    final logged = months.expand((m) => m).where((p) => p.mood != null).length;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardTitle(Tr.stats.pixelsTitle(year), Tr.stats.pixelsHint),
          const SizedBox(height: 14),
          Semantics(
            label: '${Tr.stats.pixelsTitle(year)}: $logged ${Tr.stats.loggedDays}',
            child: LayoutBuilder(
              builder: (context, box) {
                final cell = ((box.maxWidth - _labelW - _gap * 31) / 31).floorToDouble();
                if (cell <= 0) return const SizedBox.shrink();
                return Column(
                  children: [
                    for (var m = 0; m < 12; m++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: _gap),
                        child: Row(
                          children: [
                            SizedBox(
                              width: _labelW,
                              child: AppText(
                                Tr.monthsShort[m],
                                variant: TextVariant.micro,
                                color: c.textMuted,
                                style: const TextStyle(fontSize: 9),
                              ),
                            ),
                            for (final p in months[m]) ...[
                              const SizedBox(width: _gap),
                              GestureDetector(
                                onTap: idByDate[p.date] == null
                                    ? null
                                    : () => openEntryDetail(context, idByDate[p.date]!),
                                child: Container(
                                  width: cell,
                                  height: cell,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(cell / 4 < 2 ? 2 : cell / 4),
                                    color: p.mood != null
                                        ? moodColors[p.mood]
                                        : (p.date.compareTo(today) > 0 ? Colors.transparent : c.emptySlot),
                                    border: p.date.compareTo(today) > 0
                                        ? Border.all(color: c.border, width: 0.5)
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          const MoodLegend(center: false, dotRadius: 3),
        ],
      ),
    );
  }
}
