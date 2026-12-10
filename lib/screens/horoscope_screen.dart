import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../services/horoscope_service.dart';
import '../state/horoscope_store.dart';
import '../theme/app_theme.dart';
import '../widgets/horoscope_widgets.dart';
import '../widgets/ui/ui.dart';

/// Burç yorumu: Günlük / Haftalık / Aylık (Ana Sayfa → Burcun kartı)
class HoroscopeScreen extends StatefulWidget {
  const HoroscopeScreen({super.key});

  @override
  State<HoroscopeScreen> createState() => _HoroscopeScreenState();
}

class _HoroscopeScreenState extends State<HoroscopeScreen> {
  HoroscopePeriod _period = HoroscopePeriod.daily;

  @override
  void initState() {
    super.initState();
    context.read<HoroscopeStore>().ensure(_period);
  }

  void _select(HoroscopePeriod p) {
    setState(() => _period = p);
    context.read<HoroscopeStore>().ensure(p);
  }

  String _periodLabel(HoroscopePeriod p) => switch (p) {
    HoroscopePeriod.daily => Tr.horoscope.daily,
    HoroscopePeriod.weekly => Tr.horoscope.weekly,
    HoroscopePeriod.monthly => Tr.horoscope.monthly,
  };

  String _overline(HoroscopePeriod p) => switch (p) {
    HoroscopePeriod.daily => Tr.horoscope.today,
    HoroscopePeriod.weekly => Tr.horoscope.thisWeek,
    HoroscopePeriod.monthly => Tr.horoscope.thisMonth,
  };

  Future<void> _change() async {
    await pickZodiac(context);
    if (!mounted) return;
    final store = context.read<HoroscopeStore>();
    if (store.sign == null) {
      Navigator.of(context).pop(); // "gösterme" seçildi
    } else {
      store.ensure(_period);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sign = context.select<HoroscopeStore, ZodiacSign?>((s) => s.sign);

    return AppScreen(
      bottomSafeArea: true,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppIconButton(
            icon: AppIcons.back,
            variant: IconButtonVariant.plain,
            label: Tr.entry.back,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        ScreenHeader(title: Tr.horoscope.screenTitle),
        if (sign != null) ...[
          AppCard(
            color: c.primarySoft,
            child: Row(
              children: [
                ZodiacBadge(sign: sign, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(sign.label, variant: TextVariant.displayXs),
                      const SizedBox(height: 2),
                      AppText(sign.dates, variant: TextVariant.caption, color: c.textMuted),
                    ],
                  ),
                ),
                Pressable(
                  onTap: _change,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: AppText(Tr.horoscope.change, variant: TextVariant.bodyStrong, color: c.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SegmentedControl<HoroscopePeriod>(
            value: _period,
            onChanged: _select,
            options: [for (final p in HoroscopePeriod.values) SegmentOption(p, _periodLabel(p))],
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(_overline(_period), variant: TextVariant.overlineSm, color: c.primary),
                const SizedBox(height: 10),
                HoroscopeBody(period: _period),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        AppText(Tr.horoscope.footer, variant: TextVariant.caption, color: c.textMuted),
        const SizedBox(height: 16),
      ],
    );
  }
}
