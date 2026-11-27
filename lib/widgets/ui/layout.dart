import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'app_text.dart';
import 'pressable.dart';

/// Figma'daki yuvarlak köşeli kartlar (22px köşe, 18px iç boşluk).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.color, this.radius = Radii.card, this.padding});

  final Widget child;

  /// Zemin rengi: verilmezse beyaz kart (`colors.surface`)
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(18),
      decoration: BoxDecoration(color: color ?? context.colors.surface, borderRadius: BorderRadius.circular(radius)),
      child: child,
    );
  }
}

/// Her ekranın dış kabı: arka plan rengi, çentik/durum çubuğu boşluğu (SafeArea)
/// ve Figma'daki 24px yan boşluk.
class AppScreen extends StatelessWidget {
  const AppScreen({super.key, required this.children, this.scroll = true, this.bottomSafeArea = false});

  final List<Widget> children;

  /// İçerik uzunsa kaydırılabilir olsun mu? (varsayılan: evet)
  final bool scroll;

  /// Sekme ekranlarında alt boşluğu sekme çubuğu yönetir; açılan sayfalarda true verilir.
  final bool bottomSafeArea;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.fromLTRB(Spacing.screen, 0, Spacing.screen, Spacing.xl);
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        bottom: bottomSafeArea,
        child: scroll
            ? SingleChildScrollView(
                padding: padding,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              )
            : Padding(
                padding: padding,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
      ),
    );
  }
}

/// Figma'daki "Üst alan": Lora başlık + gri alt başlık + isteğe bağlı sağ buton.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, this.overline, required this.title, this.subtitle, this.trailing});

  /// Büyük harfli üst yazı, ör. "17 KASIM 2026, SALI"
  final String? overline;
  final String title;
  final String? subtitle;

  /// Sağdaki yuvarlak buton (bildirim, yeni kayıt …)
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 24),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (overline != null) ...[
                  AppText(overline!, variant: TextVariant.overline, color: c.textMuted),
                  const SizedBox(height: 10),
                ],
                Semantics(header: true, child: AppText(title, variant: TextVariant.display)),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  AppText(
                    subtitle!,
                    variant: TextVariant.bodySm,
                    color: c.textMuted,
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ],
      ),
    );
  }
}

/// "Bu haftaki yolculuğun   Tümü →" gibi bölüm başlıkları.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Semantics(header: true, child: AppText(title, variant: TextVariant.heading)),
          ),
          if (actionLabel != null && onAction != null)
            Pressable(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: AppText('$actionLabel →', variant: TextVariant.label, color: context.colors.primary),
              ),
            ),
        ],
      ),
    );
  }
}

/// Figma "Duygu halkası": iç içe iki yumuşak oval halka (onboarding, kilit ekranı, boş durumlar).
class Rings extends StatelessWidget {
  const Rings({super.key, required this.child, this.outer = const Size(182, 156), this.inner = const Size(146, 138)});

  final Widget child;
  final Size outer;
  final Size inner;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: outer.width,
      height: outer.height,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.ringOuter, borderRadius: BorderRadius.circular(outer.height / 2)),
      child: Container(
        width: inner.width,
        height: inner.height,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.ringInner, borderRadius: BorderRadius.circular(inner.height / 2)),
        child: child,
      ),
    );
  }
}
