import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'app_icon.dart';
import 'app_text.dart';
import 'pressable.dart';

enum ButtonVariant {
  /// Dolu mor (Figma "Kaydımı kaydet")
  primary,

  /// Açık mor zemin
  ghost,

  /// Geri alınamaz işlem (kırmızı çerçeve)
  danger,
}

/// Figma'daki 52px yüksek, 16px köşeli ana buton. Basınca hafif titreşim verir.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ButtonVariant.primary,
    this.trailing,
    this.loading = false,
    this.disabled = false,
    this.semanticHint,
  });

  final String label;
  final VoidCallback onPressed;
  final ButtonVariant variant;

  /// Yazının sağında gösterilecek ikon (ör. "+")
  final AppIcons? trailing;
  final bool loading;
  final bool disabled;
  final String? semanticHint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = switch (variant) {
      ButtonVariant.primary => c.primary,
      ButtonVariant.ghost => c.primarySoft,
      ButtonVariant.danger => Colors.transparent,
    };
    final fg = switch (variant) {
      ButtonVariant.primary => c.onPrimary,
      ButtonVariant.ghost => c.primary,
      ButtonVariant.danger => c.danger,
    };
    final inactive = disabled || loading;

    return Pressable(
      onTap: inactive ? null : onPressed,
      haptic: Haptic.light,
      pressedOpacity: 0.85,
      semanticLabel: label,
      semanticHint: semanticHint,
      excludeChildSemantics: true,
      child: Opacity(
        opacity: disabled ? 0.5 : 1,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(Radii.button),
            border: variant == ButtonVariant.danger ? Border.all(color: c.danger) : null,
          ),
          child: loading
              ? SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: AppText(label, variant: TextVariant.button, color: fg, align: TextAlign.center),
                    ),
                    if (trailing != null) ...[const SizedBox(width: 12), AppIcon(trailing!, color: fg, size: 18)],
                  ],
                ),
        ),
      ),
    );
  }
}

enum IconButtonVariant {
  /// Figma'daki beyaz yuvarlak (zil)
  filled,

  /// Mor dolu yuvarlak (Günlüğüm "Yeni günlük yaz")
  primary,

  /// Zeminsiz (geri oku)
  plain,
}

/// 44×44 yuvarlak ikon butonu. `label` ekran okuyucu için zorunlu: ikonun ne yaptığını söyler.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.variant = IconButtonVariant.filled,
  });

  final AppIcons icon;
  final String label;
  final VoidCallback onPressed;
  final IconButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = switch (variant) {
      IconButtonVariant.primary => c.primary,
      IconButtonVariant.filled => c.surface,
      IconButtonVariant.plain => Colors.transparent,
    };
    return Tooltip(
      message: label,
      child: Pressable(
        onTap: onPressed,
        semanticLabel: label,
        child: Container(
          width: minTouch,
          height: minTouch,
          alignment: variant == IconButtonVariant.plain ? Alignment.centerLeft : Alignment.center,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: AppIcon(icon, color: variant == IconButtonVariant.primary ? c.onPrimary : c.text),
        ),
      ),
    );
  }
}
