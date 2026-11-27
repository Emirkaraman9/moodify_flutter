import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'mood.dart';
import 'ui/ui.dart';

/// Figma "04 · Günlüğüm" kartı: tarih, başlık, notun ilk iki satırı, "İyi · Etiket" satırı,
/// sağ üstte ruh hali yüzü. Dokununca kayıt detayı açılır.
/// Başlık yoksa ruh hali adı başlık olarak kullanılır.
class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.entry, required this.tags});

  final Entry entry;
  final List<Tag> tags;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tagNames = [
      for (final id in entry.tagIds)
        for (final t in tags)
          if (t.id == id) t.name,
    ].take(2);
    final meta = [Tr.mood(entry.mood), ...tagNames].join('  ·  ');
    final title = entry.title ?? Tr.mood(entry.mood);

    return Pressable(
      onTap: () => openEntryDetail(context, entry.id),
      scaleTo: 0.97,
      semanticLabel: '${formatCardDate(entry.date)}. $title. $meta',
      excludeChildSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(Radii.card - 2)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(formatCardDate(entry.date), variant: TextVariant.overlineSm, color: c.textMuted),
                      const SizedBox(height: 8),
                      AppText(title, variant: TextVariant.subheading, maxLines: 1),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                MoodFace(mood: entry.mood, size: 38),
              ],
            ),
            if (entry.note != null) ...[
              const SizedBox(height: 6),
              AppText(entry.note!, variant: TextVariant.caption, color: c.textMuted, maxLines: 2),
            ],
            const SizedBox(height: 10),
            AppText(meta, variant: TextVariant.tab, color: c.primary, maxLines: 1),
          ],
        ),
      ),
    );
  }
}

/// Figma "Haftalık ruh halleri": son 7 gün (bugün en sağda).
/// Kayıtlı gün → renkli yüz, dokununca detay. Boş gün → açık daire, dokununca o güne kayıt ekle.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.entries});

  final List<Entry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final byDate = {for (final e in entries) e.date: e};
    final today = DateTime.now();
    final todayStr = toIsoDate(today);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < 7; i++)
            Builder(
              builder: (context) {
                final d = addDays(today, i - 6);
                final iso = toIsoDate(d);
                final entry = byDate[iso];
                final isToday = iso == todayStr;
                final label = formatLongDate(iso);
                return Pressable(
                  onTap: () => entry != null ? openEntryDetail(context, entry.id) : openEntryForm(context, date: iso),
                  pressedOpacity: 0.6,
                  semanticLabel: entry != null
                      ? Tr.home.dayFilled(label, Tr.mood(entry.mood))
                      : Tr.home.dayEmpty(label),
                  excludeChildSemantics: true,
                  child: SizedBox(
                    width: 40,
                    child: Column(
                      children: [
                        AppText(Tr.weekdaysShort[weekdayIndex(d)], variant: TextVariant.labelSm, color: c.textMuted),
                        const SizedBox(height: 10),
                        MoodFace(mood: entry?.mood, size: 38, showPlus: entry == null && isToday),
                        const SizedBox(height: 10),
                        AppText(
                          '${d.day}',
                          variant: TextVariant.labelSm,
                          color: isToday ? c.primary : c.textMuted,
                          style: isToday ? bold : regular,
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

/// Kayıt tarihini değiştirme: ‹ 17 Kasım 2026, Salı ›
/// Geçmiş günleri doldurmak için geri gidilebilir; geleceğe kayıt eklenemez (sağ ok bugünde kapanır).
class DateStepper extends StatelessWidget {
  const DateStepper({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isToday = value.compareTo(todayIso()) >= 0;
    void step(int n) => onChanged(toIsoDate(addDays(fromIsoDate(value), n)));

    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          StepArrow(label: Tr.entry.prevDay, onTap: () => step(-1), rotate: 180),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: '${Tr.entry.dateLabel}: ${formatLongDate(value)}',
              excludeSemantics: true,
              child: AppText(formatLongDate(value), variant: TextVariant.bodyStrong, align: TextAlign.center),
            ),
          ),
          StepArrow(label: Tr.entry.nextDay, onTap: isToday ? null : () => step(1)),
        ],
      ),
    );
  }
}

/// ‹ / › ok butonu (tarih, ay ve dönem gezinmede ortak).
/// `onTap` null ise soluk ve dokunulamaz (ör. gelecek gün).
class StepArrow extends StatelessWidget {
  const StepArrow({super.key, required this.label, required this.onTap, this.rotate = 0});

  final String label;
  final VoidCallback? onTap;
  final double rotate;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      semanticLabel: label,
      child: Opacity(
        opacity: onTap == null ? 0.25 : 1,
        child: SizedBox(
          width: minTouch,
          height: minTouch,
          child: Center(child: AppIcon(AppIcons.chevron, rotate: rotate)),
        ),
      ),
    );
  }
}
