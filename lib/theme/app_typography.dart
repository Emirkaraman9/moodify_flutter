import 'package:flutter/widgets.dart';

/// Yazı tipi aileleri (pubspec.yaml'daki `fonts:` bölümüyle aynı adlar).
class Fonts {
  static const serif = 'Lora';
  static const sans = 'DMSans';
}

/// Figma'daki metin stilleri. Ekranlarda bunları `AppText('...', variant: TextVariant.body)` ile kullanırız.
///
/// Flutter'da satır yüksekliği `height` ile verilir ve yazı boyutunun katıdır:
/// Figma'da 14px yazı / 20px satır → height = 20 / 14.
enum TextVariant {
  /// "Merhaba, Deniz", "Günlüğüm" gibi ekran başlıkları
  display(TextStyle(fontFamily: Fonts.serif, fontSize: 29, height: 37 / 29)),

  /// Kahraman kart başlığı "Her duyguya burada yer var."
  displaySm(TextStyle(fontFamily: Fonts.serif, fontSize: 26, height: 33 / 26)),

  /// Profil kartındaki isim
  displayXs(TextStyle(fontFamily: Fonts.serif, fontSize: 23, height: 29 / 23)),

  /// İstatistik özetindeki büyük sayı "4,0"
  stat(TextStyle(fontFamily: Fonts.serif, fontSize: 34, height: 42 / 34)),

  /// "Şu an nasıl hissediyorsun?"
  title(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 19, height: 25 / 19)),

  /// Bölüm başlıkları "Bu haftaki yolculuğun"
  heading(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 17, height: 22 / 17)),

  /// Günlük kartı başlığı
  subheading(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 16, height: 21 / 16)),

  /// Ayar satırı / vurgulu küçük metin
  bodyStrong(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 13, height: 17 / 13)),

  /// Buton metni
  button(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 15, height: 20 / 15)),

  /// Gövde / günlük metni
  body(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w400, fontSize: 14, height: 20 / 14)),

  /// Alt başlık / açıklama
  bodySm(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w400, fontSize: 13, height: 17 / 13)),

  /// Küçük açıklama
  caption(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w400, fontSize: 12, height: 16 / 12)),

  /// Çip ve küçük etiketler
  label(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w500, fontSize: 12, height: 16 / 12)),

  /// Gün harfleri, ruh hali etiketleri
  labelSm(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w500, fontSize: 11, height: 14 / 11)),

  /// "17 KASIM 2026, SALI" gibi büyük harfli üst yazılar
  overline(
    TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 10, height: 13 / 10, letterSpacing: 0.6),
  ),

  /// Kart üst yazısı "16 KASIM · PAZARTESİ"
  overlineSm(
    TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w700, fontSize: 9, height: 12 / 9, letterSpacing: 0.5),
  ),

  /// Grafik eksen yazıları, küçük notlar
  micro(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w400, fontSize: 10, height: 13 / 10)),

  /// Alt gezinme sekme yazıları
  tab(TextStyle(fontFamily: Fonts.sans, fontWeight: FontWeight.w500, fontSize: 10, height: 13 / 10));

  const TextVariant(this.style);
  final TextStyle style;
}

/// Erişilebilirlik: kullanıcı telefonda yazıyı büyütürse metinler büyür,
/// ama tasarım bozulmasın diye en fazla bu kata kadar.
const double maxTextScale = 1.4;
