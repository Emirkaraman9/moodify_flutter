import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dokunma geri bildirimi türleri (telefonun hafif titreşimi)
enum Haptic { none, selection, light, success }

void haptic(Haptic h) {
  switch (h) {
    case Haptic.none:
      break;
    case Haptic.selection:
      HapticFeedback.selectionClick();
    case Haptic.light:
      HapticFeedback.lightImpact();
    case Haptic.success:
      HapticFeedback.mediumImpact();
  }
}

/// Basılınca hafifçe soluklaşan (ya da küçülen) dokunma alanı.
///
/// Neden Material'in `InkWell`'i değil? Figma'daki tasarımda dalga (ripple) efekti yok;
/// Expo sürümündeki gibi "basınca soluklaş / küçül" hissini birebir vermek istiyoruz.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedOpacity = 0.7,
    this.scaleTo,
    this.haptic = Haptic.none,
    this.semanticLabel,
    this.semanticHint,
    this.isButton = true,
    this.selected,
    this.checked,
    this.excludeChildSemantics = false,
  });

  final Widget child;

  /// null = dokunulamaz (devre dışı)
  final VoidCallback? onTap;
  final double pressedOpacity;

  /// Verilirse basılıyken bu orana küçülür (kartlarda 0.97)
  final double? scaleTo;
  final Haptic haptic;
  final String? semanticLabel;
  final String? semanticHint;
  final bool isButton;
  final bool? selected;
  final bool? checked;

  /// true: içteki metinleri ayrı ayrı okuma, sadece `semanticLabel`'ı oku
  final bool excludeChildSemantics;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool v) {
    if (widget.onTap != null && _pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (widget.scaleTo != null) {
      child = AnimatedScale(
        scale: _pressed ? widget.scaleTo! : 1,
        duration: Duration(milliseconds: _pressed ? 90 : 220),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: child,
      );
    } else {
      child = AnimatedOpacity(
        opacity: _pressed ? widget.pressedOpacity : 1,
        duration: const Duration(milliseconds: 90),
        child: child,
      );
    }

    return Semantics(
      button: widget.isButton && widget.onTap != null,
      enabled: widget.onTap != null,
      selected: widget.selected,
      checked: widget.checked,
      label: widget.semanticLabel,
      hint: widget.semanticHint,
      excludeSemantics: widget.excludeChildSemantics,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                haptic(widget.haptic);
                widget.onTap!();
              },
        child: MouseRegion(cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer, child: child),
      ),
    );
  }
}
