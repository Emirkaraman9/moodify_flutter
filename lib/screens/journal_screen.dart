import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../state/entries_store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/entry_widgets.dart';
import '../widgets/month_calendar.dart';
import '../widgets/mood.dart';
import '../widgets/ui/ui.dart';

enum _Filter { all, moods, notes }

/// Günlüğüm (Figma "04 · Günlüğüm").
/// Liste görünümü: filtre + arama + aylara göre gruplanmış kartlar.
/// Takvim görünümü: aylık takvim (sağ üstteki takvim ikonuyla geçilir).
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  bool _calendar = false;
  _Filter _filter = _Filter.all;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Arama kutusuna her harf yazıldığında listeyi yeniden süz
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose(); // controller'lar mutlaka kapatılır (bellek sızıntısı olmasın)
    super.dispose();
  }

  /// Ay adına göre gruplanmış, filtrelenmiş kayıtlar: [("Kasım 2026", [...]), ...]
  List<(String, List<Entry>)> _sections(List<Entry> entries, List<Tag> tags) {
    final q = lowerTr(_search.text.trim());
    final filtered = entries.where((e) {
      if (_filter == _Filter.moods && e.note != null) return false;
      if (_filter == _Filter.notes && e.note == null) return false;
      if (q.isEmpty) return true;
      final tagNames = [
        for (final id in e.tagIds)
          for (final t in tags)
            if (t.id == id) t.name,
      ].join(' ');
      return lowerTr('${e.title ?? ''} ${e.note ?? ''} $tagNames ${Tr.mood(e.mood)}').contains(q);
    });

    final groups = <String, List<Entry>>{}; // Dart'ta Map ekleme sırasını korur
    for (final e in filtered) {
      final d = fromIsoDate(e.date);
      groups.putIfAbsent(formatMonthYear(d.year, d.month - 1), () => []).add(e);
    }
    return [for (final g in groups.entries) (g.key, g.value)];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.watch<EntriesStore>();
    final entries = store.entries;

    final header = <Widget>[
      ScreenHeader(
        title: Tr.journal.title,
        subtitle: Tr.journal.subtitle,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconButton(
              icon: _calendar ? AppIcons.list : AppIcons.calendar,
              label: _calendar ? Tr.journal.showList : Tr.journal.showCalendar,
              onPressed: () => setState(() => _calendar = !_calendar),
            ),
            const SizedBox(width: 10),
            AppIconButton(
              icon: AppIcons.plusLg,
              variant: IconButtonVariant.primary,
              label: Tr.journal.newEntry,
              onPressed: () => openEntryForm(context),
            ),
          ],
        ),
      ),
      if (!_calendar && entries.isNotEmpty) ...[
        SegmentedControl<_Filter>(
          value: _filter,
          onChanged: (f) => setState(() => _filter = f),
          options: [
            SegmentOption(_Filter.all, Tr.journal.filterAll),
            SegmentOption(_Filter.moods, Tr.journal.filterMoods),
            SegmentOption(_Filter.notes, Tr.journal.filterNotes),
          ],
        ),
        const SizedBox(height: 17),
        AppTextField(
          controller: _search,
          icon: AppIcons.search,
          placeholder: Tr.journal.search,
          textInputAction: TextInputAction.search,
          onClear: _search.clear,
        ),
        const SizedBox(height: 6),
      ],
    ];

    final List<Widget> body;
    if (store.status == LoadStatus.loading) {
      body = [const StateView.loading()];
    } else if (store.status == LoadStatus.error) {
      body = [StateView.error(message: store.error, onRetry: store.reload)];
    } else if (entries.isEmpty) {
      body = [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 40, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: MoodFace(mood: null, size: 86, showPlus: true)),
              const SizedBox(height: 20),
              AppText(Tr.journal.emptyTitle, variant: TextVariant.heading, align: TextAlign.center),
              const SizedBox(height: 6),
              AppText(Tr.journal.emptyBody, variant: TextVariant.bodySm, color: c.textMuted, align: TextAlign.center),
              const SizedBox(height: 22),
              AppButton(label: Tr.journal.emptyCta, onPressed: () => openEntryForm(context)),
            ],
          ),
        ),
      ];
    } else if (_calendar) {
      body = [
        MonthCalendar(entries: entries),
        const SizedBox(height: 12),
        AppText(Tr.journal.calendarHint, variant: TextVariant.caption, color: c.textMuted, align: TextAlign.center),
      ];
    } else {
      final sections = _sections(entries, store.tags);
      body = sections.isEmpty
          ? [
              StateView.empty(
                icon: AppIcons.search,
                title: Tr.journal.noResultsTitle,
                message: Tr.journal.noResultsBody,
              ),
            ]
          : [
              for (final (title, items) in sections) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 22, bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Semantics(header: true, child: AppText(title, variant: TextVariant.heading)),
                      ),
                      AppText(Tr.journal.count(items.length), variant: TextVariant.caption, color: c.textMuted),
                    ],
                  ),
                ),
                for (final e in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 13),
                    child: EntryCard(entry: e, tags: store.tags),
                  ),
              ],
            ];
    }

    // Uzun listelerde sadece ekranda görünen kartlar çizilsin diye ListView kullanıyoruz.
    final children = [...header, ...body];
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(Spacing.screen, 0, Spacing.screen, Spacing.xl),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: children.length,
          itemBuilder: (_, i) => children[i],
        ),
      ),
    );
  }
}
