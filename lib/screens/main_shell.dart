import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../navigation.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/ui.dart';
import 'home_screen.dart';
import 'journal_screen.dart';
import 'profile_screen.dart';
import 'stats_screen.dart';

/// Alt sekmeli ana iskelet (Figma: Ana Sayfa · Günlüğüm · İstatistikler · Profil).
///
/// `IndexedStack`: dört ekranın hepsi canlı kalır, sadece seçili olan görünür.
/// Böylece sekme değiştirince Günlüğüm'deki arama ya da İstatistikler'deki dönem kaybolmaz.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = context.watch<ShellController>().value;
    return Scaffold(
      backgroundColor: context.colors.background,
      body: IndexedStack(index: tab, children: const [HomeScreen(), JournalScreen(), StatsScreen(), ProfileScreen()]),
      bottomNavigationBar: const _TabBar(),
    );
  }
}

/// Figma "Alt gezinme" çubuğunun birebir karşılığı.
/// Hazır `NavigationBar` yerine kendimiz çiziyoruz çünkü Figma'daki "seçili sekme hapı"
/// (ikon arkasındaki 54×34 açık mor şekil) ve renkleri birebir tutsun istiyoruz.
class _TabBar extends StatelessWidget {
  const _TabBar();

  static final _items = [
    (AppIcons.home, Tr.tabs.home),
    (AppIcons.book, Tr.tabs.journal),
    (AppIcons.chart, Tr.tabs.stats),
    (AppIcons.user, Tr.tabs.profile),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shell = context.watch<ShellController>();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(9, 8, 9, bottomInset > 12 ? bottomInset : 12),
      decoration: BoxDecoration(
        color: c.tabBar,
        border: Border(top: BorderSide(color: c.border, width: 0.5)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: Pressable(
                onTap: () {
                  if (shell.value != i) {
                    haptic(Haptic.selection);
                    shell.goTo(i);
                  }
                },
                pressedOpacity: 0.8,
                selected: shell.value == i,
                semanticLabel: _items[i].$2,
                excludeChildSemantics: true,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 54,
                        height: 34,
                        decoration: BoxDecoration(
                          color: shell.value == i ? c.primarySoft : Colors.transparent,
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: Center(child: AppIcon(_items[i].$1, color: shell.value == i ? c.primary : c.textMuted)),
                      ),
                      // Sekme yazısı çok büyüyüp çubuğu taşırmasın (en fazla 1,2 kat)
                      MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.2,
                        child: AppText(
                          _items[i].$2,
                          variant: TextVariant.tab,
                          color: shell.value == i ? c.primary : c.textMuted,
                          style: shell.value == i ? bold : null,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
