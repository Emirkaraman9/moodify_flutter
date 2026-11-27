import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/models.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../state/entries_store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/mood.dart';
import '../widgets/ui/ui.dart';

/// Kayıt detay: tam metin, etiketler, düzenle / sil.
class EntryDetailScreen extends StatelessWidget {
  const EntryDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.watch<EntriesStore>();
    final entry = store.byId(id);

    final back = Align(
      alignment: Alignment.centerLeft,
      child: AppIconButton(
        icon: AppIcons.back,
        variant: IconButtonVariant.plain,
        label: Tr.entry.back,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );

    if (store.status == LoadStatus.loading) {
      return AppScreen(scroll: false, bottomSafeArea: true, children: [back, const StateView.loading()]);
    }
    if (entry == null) {
      return AppScreen(
        scroll: false,
        bottomSafeArea: true,
        children: [
          back,
          StateView.empty(icon: AppIcons.book, title: Tr.detail.notFoundTitle, message: Tr.detail.notFoundBody),
        ],
      );
    }

    final entryTags = store.tags.where((t) => entry.tagIds.contains(t.id)).toList();

    return AppScreen(
      bottomSafeArea: true,
      children: [
        back,
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 300),
          builder: (context, t, child) => Opacity(opacity: t, child: child),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              AppText(formatCardDate(entry.date), variant: TextVariant.overline, color: c.textMuted),
              const SizedBox(height: 14),
              Row(
                children: [
                  MoodFace(mood: entry.mood, size: 70),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: AppText(entry.title ?? Tr.mood(entry.mood), variant: TextVariant.display),
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          '${Tr.mood(entry.mood)} · ${entry.mood} / 5',
                          variant: TextVariant.bodyStrong,
                          color: c.primary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              AppCard(
                child: entry.note != null
                    ? AppText(
                        entry.note!,
                        variant: TextVariant.body,
                        selectable: true,
                        style: const TextStyle(height: 22 / 14),
                      )
                    : AppText(Tr.detail.noNote, variant: TextVariant.bodySm, color: c.textMuted),
              ),
              const SizedBox(height: 24),
              AppText(Tr.detail.tags, variant: TextVariant.heading),
              const SizedBox(height: 12),
              if (entryTags.isNotEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final t in entryTags) TagChip(label: t.name, selected: true)],
                )
              else
                AppText(Tr.detail.noTags, variant: TextVariant.bodySm, color: c.textMuted),
              const SizedBox(height: 24),
              AppText(
                Tr.detail.updatedAt(formatDateTime(entry.updatedAt)),
                variant: TextVariant.micro,
                color: c.textMuted,
              ),
              const SizedBox(height: 20),
              AppButton(
                label: Tr.detail.edit,
                onPressed: () => openEntryForm(context, id: entry.id),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: Tr.detail.delete,
                variant: ButtonVariant.danger,
                onPressed: () => _delete(context, entry),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _delete(BuildContext context, Entry entry) async {
    final ok = await showConfirmDialog(
      context,
      title: Tr.detail.deleteTitle,
      body: Tr.detail.deleteBody,
      confirmLabel: Tr.detail.delete,
      cancelLabel: Tr.detail.cancel,
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final store = context.read<EntriesStore>();
    final messenger = ScaffoldMessenger.of(context);
    // Önce geri dön, sonra sil: silinen kaydın ekranında bir an "bulunamadı" görünmesin
    Navigator.of(context).pop();
    await store.remove(entry.id);
    haptic(Haptic.success);
    messenger.showSnackBar(SnackBar(content: Text(Tr.detail.deleted)));
  }
}
