import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../services/stats.dart';
import '../state/entries_store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/entry_widgets.dart';
import '../widgets/stats_widgets.dart';
import '../widgets/ui/ui.dart';

/// İstatistikler (Figma "05 · İstatistikler"): Hafta / Ay / Yıl sekmeleri + dönemler arası gezinme.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Period _period = Period.week;

  /// 0 = bu dönem, -1 = bir önceki … (geleceğe gidilmez)
  int _offset = 0;

  String _averageLabel() => switch (_period) {
    Period.week => Tr.stats.averageWeek,
    Period.month => Tr.stats.averageMonth,
    Period.year => Tr.stats.averageYear,
  };

  @override
  Widget build(BuildContext context) {
    final store = context.watch<EntriesStore>();
    final range = getPeriodRange(_period, _offset);
    final inRange = entriesInRange(store.entries, range.start, range.end);
    final avg = average(inRange);
    final avgLabel = avg == null ? '–' : formatDecimal(avg);
    final highlight = weekdayHighlight(inRange);

    return AppScreen(
      children: [
        ScreenHeader(title: Tr.stats.title, subtitle: Tr.stats.subtitle),
        SegmentedControl<Period>(
          value: _period,
          onChanged: (p) => setState(() {
            _period = p;
            _offset = 0;
          }),
          options: [
            SegmentOption(Period.week, Tr.stats.week),
            SegmentOption(Period.month, Tr.stats.month),
            SegmentOption(Period.year, Tr.stats.year),
          ],
        ),

        // Dönem gezinme: ‹ 11–17 Kasım 2026 ›
        const SizedBox(height: 10),
        Row(
          children: [
            StepArrow(label: Tr.stats.prev, rotate: 180, onTap: () => setState(() => _offset--)),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: AppText(range.label, variant: TextVariant.bodyStrong, align: TextAlign.center),
              ),
            ),
            StepArrow(label: Tr.stats.next, onTap: _offset == 0 ? null : () => setState(() => _offset++)),
          ],
        ),
        const SizedBox(height: 8),

        if (store.status == LoadStatus.loading)
          const StateView.loading()
        else if (store.status == LoadStatus.error)
          StateView.error(message: store.error, onRetry: store.reload)
        else
          // AnimatedSwitcher: dönem değişince içerik yumuşakça yenisiyle yer değiştirir.
          // `key` farklı olunca Flutter bunu "yeni içerik" sayar ve geçiş animasyonu oynatır.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Column(
              key: ValueKey('${_period.name}$_offset'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _gap([
                SummaryCard(average: avgLabel, averageLabel: _averageLabel(), days: inRange.length),
                if (inRange.isEmpty)
                  AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: StateView.empty(
                      icon: AppIcons.chart,
                      title: Tr.stats.emptyTitle,
                      message: Tr.stats.emptyBody,
                    ),
                  )
                else ...[
                  TrendChart(
                    points: trendSeries(_period, range, inRange),
                    rangeLabel: range.label,
                    averageLabel: avgLabel,
                  ),
                  if (_period == Period.week)
                    WeeklySummaryCard(entries: inRange, tags: store.tags, rangeLabel: range.label)
                  else if (highlight != null)
                    InsightCard(title: highlight.title, body: highlight.body),
                  MoodDonut(distribution: moodDistribution(inRange)),
                  // Haftalık görünümde her gün zaten çizgi grafikte; gün ortalaması gereksiz tekrar olur
                  if (_period != Period.week) WeekdayChart(averages: weekdayAverages(inRange)),
                  TagImpactList(items: tagImpact(inRange, store.tags)),
                  TopWords(words: topWords(inRange)),
                ],
                if (_period == Period.year) YearPixels(entries: store.entries, year: range.start.year),
              ]),
            ),
          ),
      ],
    );
  }

  /// Kartların arasına 18px boşluk koyar
  List<Widget> _gap(List<Widget> items) => [
    for (var i = 0; i < items.length; i++) ...[if (i > 0) const SizedBox(height: 18), items[i]],
  ];
}
