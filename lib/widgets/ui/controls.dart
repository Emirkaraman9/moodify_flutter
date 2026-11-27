import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/tr.dart';
import '../../theme/app_theme.dart';
import 'app_icon.dart';
import 'app_text.dart';
import 'pressable.dart';

/// Figma'daki etiket çipi: seçili değilken beyaz + gri yazı,
/// seçiliyken açık mor zemin + mor kenarlık + kalın mor yazı.
class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.label, this.selected = false, this.onTap, this.count});

  final String label;
  final bool selected;

  /// Verilmezse çip sadece gösterim amaçlıdır (dokunulamaz)
  final VoidCallback? onTap;

  /// Sağda küçük sayı (kelime çiplerinde tekrar sayısı)
  final int? count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      constraints: const BoxConstraints(minHeight: 34),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: selected ? c.primarySoft : c.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: selected ? c.primaryBorder : c.surface),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            label,
            variant: TextVariant.label,
            color: selected ? c.primary : c.textMuted,
            style: selected ? bold : null,
          ),
          if (count != null) ...[
            const SizedBox(width: 6),
            AppText('$count', variant: TextVariant.labelSm, color: c.primary.withValues(alpha: 0.8)),
          ],
        ],
      ),
    );
    if (onTap == null) return box;
    return Pressable(
      onTap: onTap,
      haptic: Haptic.selection,
      pressedOpacity: 0.75,
      checked: selected,
      semanticLabel: label,
      excludeChildSemantics: true,
      child: box,
    );
  }
}

/// Figma'daki anahtar: 43×25 mor iz, 17px beyaz top. Sistem anahtarı yerine birebir tasarım.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged, required this.label});

  final bool value;
  final ValueChanged<bool> onChanged;

  /// Ekran okuyucu için anahtarın ne yaptığı
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      label: label,
      child: Pressable(
        onTap: () => onChanged(!value),
        haptic: Haptic.selection,
        isButton: false,
        child: Padding(
          padding: const EdgeInsets.all(8), // dokunma alanını büyütür
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 43,
            height: 25,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: value ? c.primary : c.border, borderRadius: BorderRadius.circular(13)),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 17,
                height: 17,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SegmentOption<T> {
  const SegmentOption(this.value, this.label);
  final T value;
  final String label;
}

/// Figma'daki "Dönem seçimi" / "Kayıt filtreleri": gri zeminde kayan beyaz seçim kutusu.
/// Beyaz kutu, seçim değişince yaylanarak yeni seçeneğin altına kayar.
class SegmentedControl<T> extends StatelessWidget {
  const SegmentedControl({super.key, required this.options, required this.value, required this.onChanged});

  final List<SegmentOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final index = options.indexWhere((o) => o.value == value).clamp(0, options.length - 1);
    final x = options.length == 1 ? 0.0 : -1 + 2 * index / (options.length - 1);

    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.segment, borderRadius: BorderRadius.circular(15)),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutBack,
              alignment: Alignment(x, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / options.length,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final o in options)
                Expanded(
                  child: Pressable(
                    onTap: o.value == value ? () {} : () => onChanged(o.value),
                    haptic: o.value == value ? Haptic.none : Haptic.selection,
                    pressedOpacity: 1,
                    selected: o.value == value,
                    semanticLabel: o.label,
                    excludeChildSemantics: true,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      alignment: Alignment.center,
                      child: AppText(
                        o.label,
                        variant: TextVariant.label,
                        color: o.value == value ? c.primary : c.textMuted,
                        style: o.value == value ? bold : null,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Figma'daki beyaz, ince kenarlıklı giriş alanı. `multiline: true` verilirse günlük notu alanına
/// dönüşür (Figma "Günlük notu alanı": 114px yükseklik, 18px köşe).
///
/// `TextEditingController` nedir? Alandaki yazıyı tutan nesne. Ekran, yazıyı ondan okur
/// (`controller.text`) ve değişiklikleri dinleyebilir.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.icon,
    this.multiline = false,
    this.maxLength,
    this.showCounter = false,
    this.onClear,
    this.autofocus = false,
    this.onSubmitted,
    this.onChanged,
    this.textInputAction,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.textCapitalization,
    this.autofillHints,
    this.trailing,
  });

  final TextEditingController controller;
  final String placeholder;

  /// Solda gösterilecek ikon (arama alanında büyüteç)
  final AppIcons? icon;
  final bool multiline;
  final int? maxLength;

  /// Sağ altta "63 / 2.000" sayacı gösterilsin mi
  final bool showCounter;

  /// Doluyken sağda "temizle" butonu
  final VoidCallback? onClear;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;

  /// Şifre alanı: yazılanlar nokta olarak görünür
  final bool obscureText;

  /// Verilmezse düz metin klavyesi (e-posta için `TextInputType.emailAddress`)
  final TextInputType? keyboardType;

  /// Verilmezse cümle başı büyük harf (e-posta/şifrede `none` olmalı)
  final TextCapitalization? textCapitalization;

  /// Telefonun şifre yöneticisi doldurabilsin diye (ör. `AutofillHints.email`)
  final Iterable<String>? autofillHints;

  /// Sağda gösterilecek ek buton (ör. şifreyi göster/gizle)
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final textStyle = (multiline ? TextVariant.body : TextVariant.bodySm).style.copyWith(color: c.text);

    return Container(
      constraints: BoxConstraints(minHeight: multiline ? 114 : 46),
      padding: EdgeInsets.fromLTRB(15, multiline ? 4 : 0, 15, multiline ? 10 : 0),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(multiline ? Radii.input : 14),
      ),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              children: [
                if (icon != null) ...[AppIcon(icon!, color: c.textMuted), const SizedBox(width: 11)],
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    onSubmitted: onSubmitted,
                    onChanged: onChanged,
                    textInputAction: textInputAction ?? (multiline ? TextInputAction.newline : TextInputAction.done),
                    keyboardType: keyboardType ?? (multiline ? TextInputType.multiline : TextInputType.text),
                    textCapitalization: textCapitalization ?? TextCapitalization.sentences,
                    obscureText: obscureText,
                    enableSuggestions: !obscureText,
                    autocorrect: !obscureText,
                    autofillHints: autofillHints,
                    minLines: multiline ? 3 : 1,
                    maxLines: multiline ? null : 1,
                    // Kendi sayacımızı gösterdiğimiz için Flutter'ın varsayılan sayacı yerine sınırlayıcı kullanıyoruz
                    inputFormatters: [if (maxLength != null) LengthLimitingTextInputFormatter(maxLength)],
                    style: textStyle,
                    cursorColor: c.primary,
                    decoration: InputDecoration(
                      hintText: placeholder,
                      hintStyle: textStyle.copyWith(color: c.textMuted),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                if (onClear != null && value.text.isNotEmpty)
                  Pressable(
                    onTap: onClear,
                    semanticLabel: Tr.journal.clearSearch,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: AppText('✕', variant: TextVariant.label, color: c.textMuted),
                    ),
                  ),
                ?trailing,
              ],
            ),
            if (showCounter && maxLength != null)
              AppText(Tr.entry.counter(value.text.length, maxLength!), variant: TextVariant.micro, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}
