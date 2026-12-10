import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../navigation.dart';
import '../services/horoscope_service.dart';
import '../services/insights.dart';
import '../services/stats.dart';
import '../state/auth_store.dart';
import '../state/entries_store.dart';
import '../state/horoscope_store.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/entry_widgets.dart';
import '../widgets/horoscope_widgets.dart';
import '../widgets/insight_widgets.dart';
import '../widgets/mood.dart';
import '../widgets/ui/ui.dart';

/// Ana Sayfa (Figma "02 · Ana sayfa")
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // context.watch: bu store değişince ekran kendini yeniden çizer
    final userName = context.select<AuthStore, String?>((a) => a.user?.name);
    final store = context.watch<EntriesStore>();
    final shell = context.read<ShellController>();

    final todayEntry = store.byDate(todayIso());
    final streak = currentStreak(store.entries);
    final recent = store.entries.take(3).toList();
    final reminderOn = context.select<SettingsStore, bool>((s) => s.reminderEnabled);
    final insights = buildInsights(store.entries, store.tags, reminderOn: reminderOn);

    void openToday() => openEntryForm(context, id: todayEntry?.id);

    return AppScreen(
      children: [
        ScreenHeader(
          overline: formatOverlineDate(DateTime.now()),
          title: userName != null ? '${Tr.home.greeting}, $userName' : Tr.home.greeting,
          subtitle: Tr.home.subtitle,
          trailing: AppIconButton(
            icon: AppIcons.bell,
            label: Tr.home.notifications,
            onPressed: () => shell.goTo(Tabs.profile),
          ),
        ),
        if (store.status == LoadStatus.error)
          StateView.error(message: store.error, onRetry: store.reload)
        else ...[
          // Kahraman kart: "Bugün nasılsın?"
          _FadeInUp(
            child: AppCard(
              color: c.primarySoft,
              radius: Radii.hero,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText(
                              todayEntry != null ? Tr.home.heroDoneOverline : Tr.home.heroOverline,
                              variant: TextVariant.overline,
                              color: c.primary,
                            ),
                            const SizedBox(height: 13),
                            AppText(
                              todayEntry != null ? Tr.home.heroDoneTitle(Tr.mood(todayEntry.mood)) : Tr.home.heroTitle,
                              variant: TextVariant.displaySm,
                            ),
                            const SizedBox(height: 10),
                            AppText(
                              todayEntry != null ? Tr.home.heroDoneSubtitle : Tr.home.heroSubtitle,
                              variant: TextVariant.bodySm,
                              color: c.textMuted,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      MoodFace(
                        mood: todayEntry?.mood ?? 5,
                        size: 70,
                        background: todayEntry != null ? null : c.ringCore,
                      ),
                    ],
                  ),
                  if (todayEntry == null) ...[
                    const SizedBox(height: 18),
                    AppText(Tr.home.quickPickHint, variant: TextVariant.labelSm, color: c.textMuted),
                    const SizedBox(height: 8),
                    MoodPicker(
                      value: null,
                      size: 44,
                      showFrame: false,
                      onChanged: (m) => openEntryForm(context, mood: m),
                    ),
                  ],
                  const SizedBox(height: 18),
                  AppButton(
                    label: todayEntry != null ? Tr.home.heroEditCta : Tr.home.heroCta,
                    trailing: todayEntry != null ? null : AppIcons.plus,
                    onPressed: openToday,
                  ),
                ],
              ),
            ),
          ),

          // Senin için: en önemli öneri (destek notu varsa o önce gelir)
          if (store.status == LoadStatus.ready) ...[
            const SizedBox(height: 24),
            _FadeInUp(
              delay: 40,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionHeader(
                    title: Tr.insights.homeTitle,
                    actionLabel: insights.length > 1 ? Tr.insights.seeAll : null,
                    onAction: () => openInsights(context),
                  ),
                  Pressable(
                    onTap: () => openInsights(context),
                    pressedOpacity: 0.85,
                    isButton: false,
                    child: InsightTile(insight: insights.first),
                  ),
                ],
              ),
            ),
          ],

          // Burcun: günlük yorum (internetten)
          const SizedBox(height: 24),
          const _FadeInUp(delay: 60, child: _HoroscopeCard()),

          // Haftalık şerit + seri
          const SizedBox(height: 24),
          _FadeInUp(
            delay: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  title: Tr.home.weekTitle,
                  actionLabel: Tr.home.seeAll,
                  onAction: () => shell.goTo(Tabs.journal),
                ),
                WeekStrip(entries: store.entries),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Row(
                    children: [
                      AppIcon(AppIcons.sparkle, color: c.primary, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: AppText(Tr.home.streak(streak), variant: TextVariant.label, color: c.primary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Yazma önerisi
          const SizedBox(height: 24),
          _FadeInUp(
            delay: 160,
            child: Pressable(
              onTap: () => openEntryForm(context, id: todayEntry?.id, focusNote: true),
              pressedOpacity: 0.8,
              semanticLabel: '${Tr.home.writeTitle} ${Tr.home.writeCta}',
              excludeChildSemantics: true,
              child: AppCard(
                color: c.surfaceMuted,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(Tr.home.writeTitle, variant: TextVariant.heading),
                    const SizedBox(height: 8),
                    AppText(Tr.home.writeSubtitle, variant: TextVariant.caption, color: c.textMuted),
                    const SizedBox(height: 18),
                    AppText('${Tr.home.writeCta}  →', variant: TextVariant.bodyStrong, color: c.primary),
                  ],
                ),
              ),
            ),
          ),

          // Son kayıtlar
          const SizedBox(height: 24),
          _FadeInUp(
            delay: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: Tr.home.recentTitle,
                  actionLabel: recent.isNotEmpty ? Tr.home.seeAll : null,
                  onAction: () => shell.goTo(Tabs.journal),
                ),
                if (store.status == LoadStatus.loading)
                  const StateView.loading()
                else if (recent.isEmpty)
                  AppCard(
                    child: Row(
                      children: [
                        const MoodFace(mood: null, size: 44, showPlus: true),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppText(Tr.home.recentEmptyTitle, variant: TextVariant.bodyStrong),
                              const SizedBox(height: 2),
                              AppText(Tr.home.recentEmptyBody, variant: TextVariant.caption, color: c.textMuted),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (final e in recent)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: EntryCard(entry: e, tags: store.tags),
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// "Burcun" kartı. Burç seçilmemişse seçmeye davet eder; seçiliyse günlük yorumun başını gösterir.
class _HoroscopeCard extends StatelessWidget {
  const _HoroscopeCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sign = context.select<HoroscopeStore, ZodiacSign?>((s) => s.sign);

    if (sign == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: Tr.horoscope.homeTitle),
          Pressable(
            onTap: () => pickZodiac(context),
            pressedOpacity: 0.85,
            semanticLabel: '${Tr.horoscope.pickBody} ${Tr.horoscope.pickCta}',
            excludeChildSemantics: true,
            child: AppCard(
              color: c.insight,
              radius: 20,
              child: Row(
                children: [
                  AppIcon(AppIcons.sparkle, color: c.insightInk),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(Tr.horoscope.pickBody, variant: TextVariant.bodySm),
                        const SizedBox(height: 8),
                        AppText('${Tr.horoscope.pickCta}  →', variant: TextVariant.bodyStrong, color: c.primary),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: Tr.horoscope.homeTitle,
          actionLabel: Tr.horoscope.more,
          onAction: () => openHoroscope(context),
        ),
        Pressable(
          onTap: () => openHoroscope(context),
          pressedOpacity: 0.85,
          isButton: false,
          child: AppCard(
            radius: 20,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ZodiacBadge(sign: sign),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        '${upperTr(sign.label)} · ${Tr.horoscope.today}',
                        variant: TextVariant.overlineSm,
                        color: c.primary,
                      ),
                      const SizedBox(height: 8),
                      const HoroscopeBody(period: HoroscopePeriod.daily, maxLines: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Ekran açılırken kartların sırayla aşağıdan yukarı belirmesi (Expo'daki FadeInDown).
class _FadeInUp extends StatelessWidget {
  const _FadeInUp({required this.child, this.delay = 0});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final total = 400 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      // Gecikme: animasyonun ilk `delay` ms'sinde bekle, sonra 400 ms'de oyna
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}
