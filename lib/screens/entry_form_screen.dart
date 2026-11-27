import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../state/entries_store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/entry_widgets.dart';
import '../widgets/mood.dart';
import '../widgets/ui/ui.dart';

const _noteMax = 2000;
const _titleMax = 80;

/// Kayıt ekle / düzenle (Figma "03 · Ruh halini kaydet"). Parametreler için bkz. `openEntryForm`.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({super.key, this.id, this.date, this.initialMood, this.focusNote = false});

  final int? id;
  final String? date;
  final int? initialMood;
  final bool focusNote;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  /// Düzenlenen kayıt (yeni kayıtsa null). Sadece ekran açılışında bir kez belirlenir.
  Entry? _initial;
  late String _startDate;
  late String _date;
  int? _mood;
  late Set<int> _tagIds;
  late final TextEditingController _title;
  late final TextEditingController _note;
  bool _saving = false;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<EntriesStore>();
    _initial = widget.id != null ? store.byId(widget.id!) : store.byDate(widget.date ?? todayIso());
    _startDate = _initial?.date ?? widget.date ?? todayIso();
    _date = _startDate;
    final m = widget.initialMood;
    _mood = m != null && m >= 1 && m <= 5 ? m : _initial?.mood;
    _tagIds = {...?_initial?.tagIds};
    _title = TextEditingController(text: _initial?.title ?? '')..addListener(_rebuild);
    _note = TextEditingController(text: _initial?.note ?? '')..addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  bool get _isEdit => _initial != null;

  /// Kaydedilmemiş değişiklik var mı? (Varsa çıkarken onay sorulur.)
  bool get _dirty {
    final i = _initial;
    return _date != _startDate ||
        _mood != i?.mood ||
        _title.text != (i?.title ?? '') ||
        _note.text != (i?.note ?? '') ||
        !_sameSet(_tagIds, {...?i?.tagIds});
  }

  static bool _sameSet(Set<int> a, Set<int> b) => a.length == b.length && a.containsAll(b);

  void _toggleTag(int id) => setState(() => _tagIds.contains(id) ? _tagIds.remove(id) : _tagIds.add(id));

  Future<void> _save() async {
    final mood = _mood;
    if (mood == null) return;
    setState(() => _saving = true);
    try {
      await context.read<EntriesStore>().save(
        EntryInput(date: _date, mood: mood, title: _title.text, note: _note.text, tagIds: _tagIds.toList()),
        id: _initial?.id,
      );
      haptic(Haptic.success);
      _saved = true; // kaydedildi; çıkarken "değişiklikler kaybolacak" sorusu gelmesin
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) await showInfoDialog(context, Tr.common.errorTitle, Tr.entry.saveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDiscard() async {
    final leave = await showConfirmDialog(
      context,
      title: Tr.entry.discardTitle,
      body: Tr.entry.discardBody,
      confirmLabel: Tr.entry.discardConfirm,
      cancelLabel: Tr.entry.keepEditing,
      destructive: true,
    );
    if (leave && mounted) {
      _saved = true;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.watch<EntriesStore>();
    final otherOnDate = store.entries.any((e) => e.date == _date && e.id != _initial?.id);

    // PopScope: geri tuşu / kaydırma hareketiyle çıkılmak istenirse önce onay sor
    return PopScope(
      canPop: _saved || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Spacing.screen, 4, Spacing.screen, Spacing.xl),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Üst alan
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AppIconButton(
                      icon: AppIcons.back,
                      variant: IconButtonVariant.plain,
                      label: Tr.entry.close,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    AppText(
                      _isEdit ? Tr.entry.overlineEdit : Tr.entry.overlineNew,
                      variant: TextVariant.overline,
                      color: c.textMuted,
                    ),
                    const SizedBox(width: minTouch),
                  ],
                ),
                const SizedBox(height: 8),
                Semantics(
                  header: true,
                  child: AppText(_isEdit ? Tr.entry.editTitle : Tr.entry.title, variant: TextVariant.display),
                ),
                const SizedBox(height: 18),

                // Tarih
                DateStepper(value: _date, onChanged: (d) => setState(() => _date = d)),
                if (otherOnDate) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: AppText(Tr.entry.existingNotice, variant: TextVariant.caption, color: c.primary),
                  ),
                ],

                // Ruh hali
                const SizedBox(height: 26),
                AppText(Tr.entry.moodQuestion, variant: TextVariant.title),
                const SizedBox(height: 5),
                AppText(Tr.entry.moodHint, variant: TextVariant.bodySm, color: c.textMuted),
                const SizedBox(height: 16),
                MoodPicker(value: _mood, onChanged: (m) => setState(() => _mood = m)),

                // Etiketler
                const SizedBox(height: 26),
                AppText(Tr.entry.tagsQuestion, variant: TextVariant.heading),
                const SizedBox(height: 5),
                AppText(Tr.entry.tagsHint, variant: TextVariant.caption, color: c.textMuted),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final t in store.tags)
                      TagChip(label: t.name, selected: _tagIds.contains(t.id), onTap: () => _toggleTag(t.id)),
                  ],
                ),

                // Not
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(child: AppText(Tr.entry.noteQuestion, variant: TextVariant.heading)),
                    AppText(Tr.entry.optional, variant: TextVariant.labelSm, color: c.textMuted, style: regular),
                  ],
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _title,
                  placeholder: Tr.entry.titlePlaceholder,
                  maxLength: _titleMax,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  controller: _note,
                  placeholder: Tr.entry.notePlaceholder,
                  multiline: true,
                  maxLength: _noteMax,
                  showCounter: true,
                  autofocus: widget.focusNote,
                ),

                const SizedBox(height: 18),
                Row(
                  children: [
                    AppIcon(AppIcons.lock, color: c.textMuted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: AppText(Tr.entry.privacy, variant: TextVariant.caption, color: c.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                AppButton(
                  label: Tr.entry.save,
                  onPressed: _save,
                  loading: _saving,
                  disabled: _mood == null,
                  semanticHint: _mood == null ? Tr.entry.saveDisabledHint : null,
                ),
                const SizedBox(height: 14),
                _mood == null
                    ? AppText(
                        Tr.entry.saveDisabledHint,
                        variant: TextVariant.caption,
                        color: c.textMuted,
                        align: TextAlign.center,
                      )
                    : AppText(
                        Tr.entry.footer,
                        variant: TextVariant.labelSm,
                        color: c.textMuted,
                        style: regular,
                        align: TextAlign.center,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
