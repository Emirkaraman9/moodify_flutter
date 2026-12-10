import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_theme.dart';
import 'ui/ui.dart';

/// Figma "Uygulama tercihleri" satırı: mor ikon, başlık, sağda ok / değer / anahtar, altında ince çizgi.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.last = false,
    this.danger = false,
    this.expanded,
  });

  final AppIcons icon;
  final String title;
  final String? subtitle;

  /// Sağdaki küçük değer ("Açık")
  final String? value;

  /// Sağdaki özel içerik (anahtar). Verilirse ok gösterilmez.
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Son satırda alt ayırıcı çizgi yok
  final bool last;

  /// Tehlikeli işlem (kırmızı yazı)
  final bool danger;

  /// Satırın altında açılan ek içerik (saat seçici, tema seçici)
  final Widget? expanded;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AppIcon(icon, color: danger ? c.danger : c.primary, size: 20),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title,
                  variant: TextVariant.label,
                  color: danger ? c.danger : c.text,
                  style: const TextStyle(fontSize: 13),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  AppText(subtitle!, variant: TextVariant.micro, color: c.textMuted),
                ],
              ],
            ),
          ),
          trailing ??
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (value != null) AppText(value!, variant: TextVariant.labelSm, color: c.textMuted),
                  if (onTap != null) ...[const SizedBox(width: 8), AppIcon(AppIcons.chevron, color: c.textMuted)],
                ],
              ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onTap != null)
          Pressable(
            onTap: onTap,
            pressedOpacity: 0.6,
            semanticLabel: [title, subtitle, value].whereType<String>().join(', '),
            child: row,
          )
        else
          row,
        // AnimatedSize: altta açılan içerik yumuşakça açılıp kapansın
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: expanded == null
              ? const SizedBox(width: double.infinity)
              : Padding(padding: const EdgeInsets.only(left: 33, bottom: 14), child: expanded),
        ),
        if (!last) Container(height: 1, margin: const EdgeInsets.only(left: 33), color: c.divider),
      ],
    );
  }
}

/// Basit saat seçici: saat ±1, dakika ±5. Ek paket gerektirmez ve ekran okuyucuyla da
/// rahat kullanılır ("Saat artır" gibi okunur).
class TimeStepper extends StatelessWidget {
  const TimeStepper({super.key, required this.value, required this.onChanged});

  /// "HH:MM"
  final String value;
  final ValueChanged<String> onChanged;

  static String _pad(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final p = value.split(':').map(int.parse).toList();
    final h = p[0], m = p[1];
    void set(int hour, int minute) => onChanged('${_pad((hour + 24) % 24)}:${_pad((minute + 60) % 60)}');

    // FittedBox: çok dar ekranda ya da büyük yazı boyutunda taşmak yerine hafifçe küçülsün
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Unit(
            label: Tr.time.hour,
            value: _pad(h),
            increased: _pad((h + 1) % 24),
            decreased: _pad((h + 23) % 24),
            onMinus: () => set(h - 1, m),
            onPlus: () => set(h + 1, m),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: AppText(':', variant: TextVariant.stat),
          ),
          _Unit(
            label: Tr.time.minute,
            value: _pad(m),
            increased: _pad((m + 5) % 60),
            decreased: _pad((m + 55) % 60),
            onMinus: () => set(m - 5 < 0 ? h - 1 : h, m - 5),
            onPlus: () => set(m + 5 >= 60 ? h + 1 : h, m + 5),
          ),
        ],
      ),
    );
  }
}

class _Unit extends StatelessWidget {
  const _Unit({
    required this.label,
    required this.value,
    required this.increased,
    required this.decreased,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;

  /// Ekran okuyucu "artır" denince hangi değerin geleceğini önceden söyler
  final String increased;
  final String decreased;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget btn(String sign, String semantic, VoidCallback onTap) => Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      semanticLabel: semantic,
      excludeChildSemantics: true,
      child: Container(
        width: minTouch - 6,
        height: minTouch - 6,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(19)),
        child: AppText(sign, variant: TextVariant.heading, color: c.primary),
      ),
    );

    // Semantics "adjustable": ekran okuyucuda yukarı/aşağı kaydırarak değer değiştirilebilir
    return Semantics(
      label: label,
      value: value,
      increasedValue: increased,
      decreasedValue: decreased,
      onIncrease: onPlus,
      onDecrease: onMinus,
      child: Row(
        children: [
          btn('−', Tr.time.decrease(label), onMinus),
          // Sabit genişlik yerine "en az 56": büyük yazı boyutunda kutu rakamlarla birlikte büyür,
          // "00" düğmelerin altına taşmaz. Satır yine de sığmazsa üstteki FittedBox küçültür.
          // tabularFigures: her rakam aynı genişlikte, saat değişince düğmeler kaymaz.
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: AppText(
                value,
                variant: TextVariant.stat,
                align: TextAlign.center,
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
          ),
          btn('+', Tr.time.increase(label), onPlus),
        ],
      ),
    );
  }
}
