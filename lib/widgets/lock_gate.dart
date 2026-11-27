import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../state/lock_store.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import 'mood.dart';
import 'ui/ui.dart';

/// Arka planda bu süreden kısa kalınırsa tekrar kilit sorulmaz (paylaşım menüsü, izin penceresi vb.)
const _graceMs = 30000;

/// Uygulama kilidi katmanı. Kilit ayarı açıksa:
///  - açılışta kilitli başlar ve doğrulama ister (bkz. AppBootstrap)
///  - uygulama 30 saniyeden uzun arka planda kalıp dönünce yeniden kilitlenir
/// Kilit ekranı içeriğin ÜSTÜNE çizilir; altındaki ekranlar silinmez,
/// böylece kilit açılınca kaldığın yerden devam edersin.
///
/// `WidgetsBindingObserver`: uygulamanın arka plana gidip geldiğini haber almak için.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  DateTime? _backgroundAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!context.read<SettingsStore>().lockEnabled) return;
    final lock = context.read<LockStore>();
    if (lock.authenticating) return; // doğrulama penceresinin kendisi de uygulamayı "arka plana" atar
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _backgroundAt ??= DateTime.now();
    }
    if (state == AppLifecycleState.resumed) {
      final away = _backgroundAt == null ? 0 : DateTime.now().difference(_backgroundAt!).inMilliseconds;
      _backgroundAt = null;
      if (away > _graceMs) lock.lock();
      if (lock.locked) lock.unlock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lockEnabled = context.watch<SettingsStore>().lockEnabled;
    final lock = context.watch<LockStore>();
    final show = lockEnabled && lock.locked;

    return Stack(
      children: [
        // Kilitliyken alttaki ekranlar ekran okuyucudan da gizlenir
        ExcludeSemantics(excluding: show, child: widget.child),
        if (show)
          Positioned.fill(
            child: Material(
              color: c.background,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Rings(
                          outer: const Size(170, 150),
                          inner: const Size(134, 124),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              MoodFace(mood: null, size: 86, background: c.ringCore),
                              AppIcon(AppIcons.lockMd, color: c.primary, size: 30),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Semantics(
                        header: true,
                        child: AppText(Tr.lock.title, variant: TextVariant.display, align: TextAlign.center),
                      ),
                      const SizedBox(height: 8),
                      AppText(Tr.lock.body, variant: TextVariant.body, color: c.textMuted, align: TextAlign.center),
                      const SizedBox(height: 28),
                      AppButton(label: Tr.lock.unlock, onPressed: lock.unlock, loading: lock.authenticating),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
