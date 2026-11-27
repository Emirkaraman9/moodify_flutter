import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/app_theme.dart';

/// Figma'dan indirilen ikonlar (calendar, list ve trash Figma'da yoktu; aynı çizgi stiliyle çizildi).
/// Yeni ikon eklemek için SVG'yi assets/icons'a koyup buraya bir satır ekle.
/// İkinci değer = Figma'daki orijinal boyut.
enum AppIcons {
  back('back', 24),
  bell('bell', 23),
  bellSm('bell-sm', 20),
  calendar('calendar', 22),
  chevron('chevron', 17),
  download('download', 20),
  help('help', 20),
  list('list', 22),
  lock('lock', 16),
  lockMd('lock-md', 20),
  logout('logout', 20),
  pencil('pencil', 22),
  plus('plus', 20),
  plusLg('plus-lg', 22),
  search('search', 20),
  shield('shield', 22),
  sparkle('sparkle', 22),
  sun('sun', 20),
  trash('trash', 20),
  home('tab-home', 22),
  book('tab-book', 22),
  chart('tab-chart', 22),
  user('tab-user', 22);

  const AppIcons(this.file, this.size);
  final String file;
  final double size;

  String get asset => 'assets/icons/$file.svg';
}

/// İkon widget'ı. SVG'ler tek renkli çizgi ikonlar; `ColorFilter` ile istediğimiz renge boyarız
/// (aktif/pasif sekme, koyu tema). Dekoratif olduğu için ekran okuyucudan gizlenir;
/// anlamı onu saran buton söyler.
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {super.key, this.color, this.size, this.rotate = 0});

  final AppIcons icon;

  /// Verilmezse ana metin rengi
  final Color? color;

  /// Verilmezse Figma'daki orijinal boyut kullanılır
  final double? size;

  /// Derece cinsinden döndürme (ör. sola bakan chevron = 180)
  final double rotate;

  @override
  Widget build(BuildContext context) {
    final s = size ?? icon.size;
    final svg = SvgPicture.asset(
      icon.asset,
      width: s,
      height: s,
      colorFilter: ColorFilter.mode(color ?? context.colors.text, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
    return rotate == 0 ? svg : Transform.rotate(angle: rotate * math.pi / 180, child: svg);
  }
}
