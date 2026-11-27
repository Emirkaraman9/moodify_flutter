import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../services/notification_service.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/mood.dart';
import '../widgets/settings_widgets.dart';
import '../widgets/ui/ui.dart';

/// Onboarding (Figma "01 · Giriş" ekranının görsel diliyle). Bitince Giriş Yap / Üye Ol ekranı gelir.
/// 1) Uygulama nedir  2) "Teşhis koymaz" notu  3) Hatırlatma saati
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  /// PageController: sayfalar arası kaydırmayı kodla yönetmek için ("Devam et" butonu)
  final _pages = PageController();
  int _page = 0;
  bool _reminderOn = true;
  String _time = SettingsStore.defaultReminderTime;
  bool _finishing = false;

  final _slides = Tr.onboarding.slides;
  bool get _isLast => _page == _slides.length - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int i) => _pages.animateToPage(i, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);

  Future<void> _finish() async {
    setState(() => _finishing = true);
    var reminderEnabled = _reminderOn;
    if (_reminderOn && NotificationService.isSupported) {
      final ok = await NotificationService.applyReminder(true, _time);
      if (!ok) {
        reminderEnabled = false;
        if (mounted) await showInfoDialog(context, Tr.profile.reminder, Tr.profile.notificationDenied);
      }
    }
    if (!mounted) return;
    haptic(Haptic.success);
    // hasOnboarded = true olunca kök widget otomatik olarak Giriş Yap / Üye Ol ekranına geçer
    await context.read<SettingsStore>().completeOnboarding(reminderOn: reminderEnabled, time: _time);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            // Üst alan: logo + "Atla"
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 21, 24, 0),
              child: Row(
                children: [
                  const SizedBox(width: 56),
                  Expanded(
                    child: Column(
                      children: [
                        AppText(
                          Tr.appName,
                          color: c.primary,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 28, height: 36 / 28),
                        ),
                        const SizedBox(height: 4),
                        AppText(
                          Tr.onboarding.tagline,
                          variant: TextVariant.overline,
                          color: c.textMuted,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 56,
                    child: _isLast
                        ? null
                        : Align(
                            alignment: Alignment.centerRight,
                            child: Pressable(
                              onTap: () => _goTo(_slides.length - 1),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: AppText(Tr.onboarding.skip, variant: TextVariant.label, color: c.textMuted),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),

            // Kaydırılabilir sayfalar
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _Slide(
                  index: i,
                  isLast: i == _slides.length - 1,
                  reminderOn: _reminderOn,
                  time: _time,
                  onReminderChanged: (v) => setState(() => _reminderOn = v),
                  onTimeChanged: (t) => setState(() => _time = t),
                ),
              ),
            ),

            // Alt alan: sayfa noktaları + buton
            Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.screen, 0, Spacing.screen, 12),
              child: Column(
                children: [
                  Semantics(
                    label: Tr.onboarding.page(_page + 1, _slides.length),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutBack,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _page ? 22 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _page ? c.primary : c.primaryBorder,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  AppButton(
                    label: _isLast ? Tr.onboarding.start : Tr.onboarding.next,
                    onPressed: () => _isLast ? _finish() : _goTo(_page + 1),
                    loading: _finishing,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.index,
    required this.isLast,
    required this.reminderOn,
    required this.time,
    required this.onReminderChanged,
    required this.onTimeChanged,
  });

  final int index;
  final bool isLast;
  final bool reminderOn;
  final String time;
  final ValueChanged<bool> onReminderChanged;
  final ValueChanged<String> onTimeChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final slide = Tr.onboarding.slides[index];
    final core = index == 0
        ? MoodFace(mood: 5, size: 102, background: c.ringCore)
        : Container(
            width: 102,
            height: 102,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.ringCore, shape: BoxShape.circle),
            child: AppIcon(index == 1 ? AppIcons.shield : AppIcons.bell, color: c.moodInk, size: 44),
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Spacing.screen, 36, Spacing.screen, 16),
      child: Column(
        children: [
          Rings(child: core),
          const SizedBox(height: 18),
          Semantics(
            header: true,
            child: AppText(
              slide.title,
              variant: TextVariant.display,
              align: TextAlign.center,
              style: const TextStyle(fontSize: 28, height: 36 / 28),
            ),
          ),
          const SizedBox(height: 8),
          AppText(slide.body, variant: TextVariant.body, color: c.textMuted, align: TextAlign.center),
          if (isLast) ...[
            const SizedBox(height: 24),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      AppIcon(AppIcons.bellSm, color: c.primary),
                      const SizedBox(width: 12),
                      Expanded(child: AppText(Tr.onboarding.reminderLabel, variant: TextVariant.bodyStrong)),
                      AppSwitch(value: reminderOn, onChanged: onReminderChanged, label: Tr.onboarding.reminderLabel),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    child: reminderOn
                        ? Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: TimeStepper(value: time, onChanged: onTimeChanged),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
