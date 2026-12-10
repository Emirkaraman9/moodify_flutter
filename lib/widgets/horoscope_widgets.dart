import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../services/horoscope_service.dart';
import '../state/horoscope_store.dart';
import '../theme/app_theme.dart';
import 'ui/ui.dart';

/// Burç sembolü yuvarlak içinde. Sembolün sonuna "metin olarak çiz" işareti (U+FE0E) eklenir;
/// yoksa Android ♈'yi renkli emoji kutusu olarak gösterir.
class ZodiacBadge extends StatelessWidget {
  const ZodiacBadge({super.key, required this.sign, this.size = 44});

  final ZodiacSign sign;
  final double size;

  static final _textStyle = String.fromCharCode(0xFE0E);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.insight, shape: BoxShape.circle),
        child: Text(
          '${sign.symbol}$_textStyle',
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: size * 0.48, color: c.insightInk, height: 1),
        ),
      ),
    );
  }
}

/// Alttan açılan burç seçici: 3 sütunlu ızgara + "Burç yorumu gösterme".
/// Seçilen burcu döner; "gösterme" seçilirse `(null)`, vazgeçilirse `null` (dış değer) döner.
Future<(ZodiacSign?,)?> showZodiacPicker(BuildContext context, {ZodiacSign? current}) {
  return showModalBottomSheet<(ZodiacSign?,)>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final c = ctx.colors;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.85),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Spacing.screen, 0, Spacing.screen, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(Tr.horoscope.pickTitle, variant: TextVariant.heading),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, box) {
                    const gap = 8.0;
                    final w = (box.maxWidth - 2 * gap) / 3;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final z in ZodiacSign.values)
                          SizedBox(
                            width: w,
                            child: Pressable(
                              onTap: () => Navigator.pop(ctx, (z,)),
                              selected: z == current,
                              semanticLabel: '${z.label}, ${z.dates}',
                              excludeChildSemantics: true,
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                decoration: BoxDecoration(
                                  color: z == current ? c.primarySoft : c.surfaceMuted,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: z == current ? c.primary : Colors.transparent, width: 1.5),
                                ),
                                child: Column(
                                  children: [
                                    ZodiacBadge(sign: z, size: 34),
                                    const SizedBox(height: 6),
                                    AppText(z.label, variant: TextVariant.bodyStrong, align: TextAlign.center),
                                    const SizedBox(height: 2),
                                    AppText(
                                      z.dates,
                                      variant: TextVariant.caption,
                                      color: c.textMuted,
                                      align: TextAlign.center,
                                      maxLines: 1,
                                      style: const TextStyle(fontSize: 10.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 8),
                if (current != null)
                  Pressable(
                    onTap: () => Navigator.pop(ctx, (null,)),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      alignment: Alignment.centerLeft,
                      child: AppText(Tr.horoscope.hide, variant: TextVariant.bodyStrong, color: c.danger),
                    ),
                  ),
                Pressable(
                  onTap: () => Navigator.pop(ctx),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    alignment: Alignment.centerLeft,
                    child: AppText(Tr.profile.cancel, variant: TextVariant.body, color: c.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Seçiciyi açar ve seçimi kaydeder.
Future<void> pickZodiac(BuildContext context) async {
  final store = context.read<HoroscopeStore>();
  final picked = await showZodiacPicker(context, current: store.sign);
  if (picked != null) await store.setSign(picked.$1);
}

/// Yorum metni ya da yükleniyor / hata durumu. Ana Sayfa kartı ve Burç ekranı ortak kullanır.
class HoroscopeBody extends StatelessWidget {
  const HoroscopeBody({super.key, required this.period, this.maxLines});

  final HoroscopePeriod period;

  /// Ana Sayfa'da kısaltılmış gösterim için
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.watch<HoroscopeStore>();
    final slot = store.slot(period);
    final h = slot.horoscope;

    if (slot.status == HoroscopeStatus.ready && h != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            h.text,
            variant: TextVariant.body,
            maxLines: maxLines,
            selectable: maxLines == null,
            style: maxLines != null ? const TextStyle(overflow: TextOverflow.ellipsis) : null,
          ),
          if (!h.translated) ...[
            const SizedBox(height: 8),
            AppText(Tr.horoscope.notTranslated, variant: TextVariant.caption, color: c.textMuted),
          ],
        ],
      );
    }
    if (slot.status == HoroscopeStatus.error) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(Tr.horoscope.errorTitle, variant: TextVariant.bodyStrong),
          const SizedBox(height: 4),
          AppText(Tr.horoscope.errorBody, variant: TextVariant.caption, color: c.textMuted),
          const SizedBox(height: 4),
          Pressable(
            onTap: () => store.ensure(period, retry: true),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: AppText(Tr.common.retry, variant: TextVariant.bodyStrong, color: c.primary),
            ),
          ),
        ],
      );
    }
    return Semantics(
      label: Tr.horoscope.loading,
      child: Row(
        children: [
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: c.primary)),
          const SizedBox(width: 10),
          AppText(Tr.horoscope.loading, variant: TextVariant.caption, color: c.textMuted),
        ],
      ),
    );
  }
}
