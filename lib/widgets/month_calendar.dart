import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'entry_widgets.dart';
import 'mood.dart';
import 'ui/ui.dart';

/// Aylık takvim: her gün o günün ruh hali rengine boyanır.
/// Kayıtlı güne dokununca detay, boş geçmiş güne dokununca o güne yeni kayıt açılır.
/// Gelecek günler soluk ve dokunulamaz.
///
/// Neden StatefulWidget? Gösterilen ay (`_year`, `_month`) bu widget'a ait bir durum;
/// oklarla değişince sadece takvim yeniden çizilir.
class MonthCalendar extends StatefulWidget {
  const MonthCalendar({super.key, required this.entries});

  final List<Entry> entries;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  final _now = DateTime.now();
  late int _year = _now.year;

  /// 0–11
  late int _month = _now.month - 1;

  void _move(int n) {
    final d = DateTime(_year, _month + 1 + n, 1);
    setState(() {
      _year = d.year;
      _month = d.month - 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = todayIso();
    final byDate = {for (final e in widget.entries) e.date: e};

    final lead = weekdayIndex(DateTime(_year, _month + 1, 1)); // ayın 1'inden önceki boş hücreler
    final total = daysInMonth(_year, _month);
    final cells = <int?>[...List.filled(lead, null), for (var i = 1; i <= total; i++) i];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final isCurrentMonth = _year == _now.year && _month == _now.month - 1;
    final prefix = '$_year-${(_month + 1).toString().padLeft(2, '0')}';
    final loggedThisMonth = widget.entries.where((e) => e.date.startsWith(prefix)).length;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              StepArrow(label: Tr.journal.prevMonth, onTap: () => _move(-1), rotate: 180),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  header: true,
                  child: Column(
                    children: [
                      AppText(formatMonthYear(_year, _month), variant: TextVariant.heading),
                      AppText(Tr.journal.monthSummary(loggedThisMonth), variant: TextVariant.micro, color: c.textMuted),
                    ],
                  ),
                ),
              ),
              StepArrow(label: Tr.journal.nextMonth, onTap: isCurrentMonth ? null : () => _move(1)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in Tr.weekdaysShort)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: AppText(d, variant: TextVariant.labelSm, color: c.textMuted, align: TextAlign.center),
                  ),
                ),
            ],
          ),
          // GridView yerine satır satır çiziyoruz: takvim kaydırılmaz, kartın içinde sabit durur.
          for (var row = 0; row < cells.length ~/ 7; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: _DayCell(
                        day: cells[row * 7 + col],
                        year: _year,
                        month: _month,
                        today: today,
                        byDate: byDate,
                      ),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          const MoodLegend(),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.year,
    required this.month,
    required this.today,
    required this.byDate,
  });

  final int? day;
  final int year;
  final int month;
  final String today;
  final Map<String, Entry> byDate;

  @override
  Widget build(BuildContext context) {
    if (day == null) return const SizedBox.shrink();
    final c = context.colors;
    final iso = toIsoDate(DateTime(year, month + 1, day!));
    final entry = byDate[iso];
    final future = iso.compareTo(today) > 0;
    final isToday = iso == today;
    final mood = entry?.mood;
    final label = formatLongDate(iso);

    return Pressable(
      onTap: future
          ? null
          : () => entry != null ? openEntryDetail(context, entry.id) : openEntryForm(context, date: iso),
      pressedOpacity: 0.6,
      semanticLabel: entry != null ? Tr.home.dayFilled(label, Tr.mood(entry.mood)) : Tr.home.dayEmpty(label),
      excludeChildSemantics: true,
      child: Opacity(
        opacity: future ? 0.35 : 1,
        child: FractionallySizedBox(
          widthFactor: 0.84,
          heightFactor: 0.84,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: mood != null ? moodColors[mood] : (future ? Colors.transparent : c.emptySlot),
              border: Border.all(color: isToday ? c.primary : Colors.transparent, width: 1.5),
            ),
            child: AppText(
              '$day',
              variant: TextVariant.labelSm,
              color: mood != null ? c.moodInk : (isToday ? c.primary : c.textMuted),
              style: isToday || mood != null ? bold : regular,
            ),
          ),
        ),
      ),
    );
  }
}
