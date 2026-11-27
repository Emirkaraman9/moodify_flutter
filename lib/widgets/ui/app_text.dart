import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Uygulamadaki tüm metinler için tek widget.
/// Neden? Font, renk ve satır yüksekliği her metinde otomatik doğru gelsin;
/// her ekranda tekrar tekrar `TextStyle` yazmayalım.
class AppText extends StatelessWidget {
  const AppText(
    this.text, {
    super.key,
    this.variant = TextVariant.body,
    this.color,
    this.align,
    this.maxLines,
    this.style,
    this.semanticsLabel,
    this.selectable = false,
  });

  final String text;

  /// Figma'daki metin stili (display, title, body …)
  final TextVariant variant;

  /// Verilmezse ana metin rengi (`colors.text`)
  final Color? color;
  final TextAlign? align;
  final int? maxLines;

  /// Ek stil (ör. kalın yazı için `TextStyle(fontWeight: FontWeight.w700)`)
  final TextStyle? style;
  final String? semanticsLabel;

  /// true: kullanıcı metni seçip kopyalayabilir (kayıt detayındaki not)
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final s = variant.style.copyWith(color: color ?? context.colors.text).merge(style);
    if (selectable) return SelectableText(text, style: s, textAlign: align);
    return Text(
      text,
      style: s,
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : null,
      semanticsLabel: semanticsLabel,
    );
  }
}

/// Kalın yazı kısayolu: `style: bold`
const bold = TextStyle(fontWeight: FontWeight.w700);

/// Normal (400) yazı kısayolu
const regular = TextStyle(fontWeight: FontWeight.w400);
