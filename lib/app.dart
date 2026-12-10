import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'l10n/tr.dart';
import 'navigation.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'state/app_bootstrap.dart';
import 'state/auth_store.dart';
import 'state/entries_store.dart';
import 'state/horoscope_store.dart';
import 'state/lock_store.dart';
import 'state/settings_store.dart';
import 'theme/app_theme.dart';
import 'widgets/lock_gate.dart';
import 'widgets/ui/ui.dart';

/// Uygulamanın kökü: tüm "store"ları sağlar ve temayı kurar.
///
/// `MultiProvider` nedir? Altındaki her widget `context.watch<EntriesStore>()` diyerek
/// aynı store'a ulaşabilir; store'u parametre olarak ekrandan ekrana taşımaya gerek kalmaz.
class MoodifyApp extends StatelessWidget {
  const MoodifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsStore()),
        ChangeNotifierProvider(create: (_) => EntriesStore()),
        ChangeNotifierProvider(create: (ctx) => AuthStore(ctx.read<EntriesStore>())),
        // Burç: giriş yapan kullanıcı değişince o hesabın burcunu yükler
        ChangeNotifierProxyProvider<AuthStore, HoroscopeStore>(
          create: (_) => HoroscopeStore(),
          update: (_, auth, store) => store!..bindUser(auth.user?.id),
        ),
        ChangeNotifierProvider(create: (_) => LockStore()),
        ChangeNotifierProvider(create: (_) => ShellController()),
        ChangeNotifierProvider(
          // `..start()`: oluşturulur oluşturulmaz açılışı başlat
          create: (ctx) => AppBootstrap(
            ctx.read<SettingsStore>(),
            ctx.read<AuthStore>(),
            ctx.read<EntriesStore>(),
            ctx.read<LockStore>(),
          )..start(),
        ),
      ],
      child: const _App(),
    );
  }
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) {
    final theme = context.select<SettingsStore, ThemePreference>((s) => s.theme);
    return MaterialApp(
      title: 'Moodify',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: theme.mode,
      // builder: tüm ekranların (Navigator'ın) dışını saran katman.
      // Kilit ekranı burada olduğu için açılan her sayfanın da üstünü örter.
      builder: (context, child) => _SystemBars(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: maxTextScale,
          child: LockGate(child: child!),
        ),
      ),
      home: const _RootGate(),
    );
  }
}

/// Açılış durumuna göre hangi ekranın görüneceğine karar verir:
/// yükleniyor → açılış görseli, hata → tekrar dene, ilk açılış → onboarding,
/// giriş yapılmamış → Giriş Yap / Üye Ol, değilse → sekmeler.
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final boot = context.watch<AppBootstrap>();
    final hasOnboarded = context.select<SettingsStore, bool>((s) => s.hasOnboarded);
    final signedIn = context.select<AuthStore, bool>((a) => a.isSignedIn);

    final Widget screen = switch (boot.state) {
      BootState.loading => const _Splash(),
      BootState.error => Scaffold(
        backgroundColor: context.colors.background,
        body: Center(
          child: StateView.error(message: boot.error, onRetry: boot.start),
        ),
      ),
      BootState.ready =>
        !hasOnboarded
            ? const OnboardingScreen()
            : signedIn
            ? const MainShell()
            : const AuthScreen(),
    };

    // Ekranlar arası yumuşak geçiş (ör. onboarding bitince Ana Sayfa'ya)
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: KeyedSubtree(key: ValueKey(screen.runtimeType), child: screen),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: Center(
        child: Semantics(label: Tr.common.loading, child: Image.asset('assets/images/splash-icon.png', width: 120)),
      ),
    );
  }
}

/// Durum çubuğu (saat, pil) ikonlarının rengi temaya uysun: açık temada koyu, koyu temada açık.
class _SystemBars extends StatelessWidget {
  const _SystemBars({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: context.colors.tabBar,
      ),
      child: child,
    );
  }
}
