import 'package:flutter/material.dart';

/// Renk token'ları.
///
/// Neden token? Ekranlarda `Color(0xFF7554B3)` gibi ham renk yazmak yerine
/// `context.colors.primary` yazarız. Böylece koyu temaya geçince tek yerden
/// tüm uygulamanın rengi değişir.
///
/// AÇIK tema değerleri Figma'dan birebir alınmıştır.
/// KOYU tema Figma'da olmadığı için açık paletten türetilmiştir.
///
/// `ThemeExtension` nedir? Flutter'ın kendi `ThemeData`'sına kendi renk
/// listemizi eklememizi sağlar. Tema değişince Flutter bu renkleri yumuşakça
/// geçiş yaparak (lerp) değiştirir.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.primaryBorder,
    required this.border,
    required this.emptySlot,
    required this.moodInk,
    required this.danger,
    required this.tabBar,
    required this.segment,
    required this.divider,
    required this.primaryDivider,
    required this.insight,
    required this.insightInk,
    required this.ringOuter,
    required this.ringInner,
    required this.ringCore,
  });

  /// Ekran arka planı
  final Color background;

  /// Kart / beyaz yüzey
  final Color surface;

  /// Sakin, bej tonlu ikincil kart ("Kelimelere dökmek iyi gelir")
  final Color surfaceMuted;

  /// Ana metin
  final Color text;

  /// İkincil metin, açıklamalar, pasif sekme
  final Color textMuted;

  /// Marka moru: butonlar, aktif sekme, bağlantılar
  final Color primary;

  /// Mor buton üzerindeki metin
  final Color onPrimary;

  /// Açık mor zemin: kahraman kart, seçili sekme, seçili çip
  final Color primarySoft;

  /// Seçili çip / seçili ruh hali kenarlığı
  final Color primaryBorder;

  /// İnce ayırıcı çizgiler, input kenarlığı
  final Color border;

  /// Bugün henüz kayıt yoksa gösterilen boş daire
  final Color emptySlot;

  /// Ruh hali yüzlerinin çizgi rengi (pastel dairelerin üstünde)
  final Color moodInk;

  /// Silme gibi geri alınamaz işlemler
  final Color danger;

  /// Alt gezinme çubuğu zemini
  final Color tabBar;

  /// Segment kontrol (Hafta/Ay/Yıl, filtreler) zemini
  final Color segment;

  /// Liste satırları arası çok açık ayırıcı, grafik yardımcı çizgileri
  final Color divider;

  /// Mor kart içindeki dikey ayırıcı
  final Color primaryDivider;

  /// "Kişisel farkındalık" kartı zemini ve ikon rengi
  final Color insight;
  final Color insightInk;

  /// Onboarding'deki iç içe halkalar (dıştan içe)
  final Color ringOuter;
  final Color ringInner;
  final Color ringCore;

  static const light = AppColors(
    background: Color(0xFFFAF8F4),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF0EEE7),
    text: Color(0xFF302C3E),
    // Figma: #777181. Küçük metinde WCAG AA (4.5:1) kontrastı için bir ton koyulaştırıldı.
    textMuted: Color(0xFF6B6576),
    primary: Color(0xFF7554B3),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFECE4F7),
    primaryBorder: Color(0xFFB6A1D2),
    border: Color(0xFFE9E3EA),
    emptySlot: Color(0xFFF2EEF7),
    moodInk: Color(0xFF423553),
    danger: Color(0xFFB3474F),
    tabBar: Color(0xFFFFFFFF),
    segment: Color(0xFFEEEAF0),
    divider: Color(0xFFF1EDF2),
    primaryDivider: Color(0xFFD8CCE5),
    insight: Color(0xFFEEF0E7),
    insightInk: Color(0xFF64734F),
    ringOuter: Color(0xFFF1EBF5),
    ringInner: Color(0xFFE6D9F0),
    ringCore: Color(0xFFD4BFEA),
  );

  static const dark = AppColors(
    background: Color(0xFF17151C),
    surface: Color(0xFF221F29),
    surfaceMuted: Color(0xFF2A2631),
    text: Color(0xFFF3F0F7),
    textMuted: Color(0xFFA9A3B3),
    primary: Color(0xFFB79DE6),
    onPrimary: Color(0xFF1C1626),
    primarySoft: Color(0xFF30283F),
    primaryBorder: Color(0xFF6D5A8C),
    border: Color(0xFF34303C),
    emptySlot: Color(0xFF2A2534),
    moodInk: Color(0xFF423553),
    danger: Color(0xFFE58A90),
    tabBar: Color(0xFF1D1A23),
    segment: Color(0xFF2A2631),
    divider: Color(0xFF2C2833),
    primaryDivider: Color(0xFF4A3F5C),
    insight: Color(0xFF252A20),
    insightInk: Color(0xFFA9B98F),
    ringOuter: Color(0xFF221D2B),
    ringInner: Color(0xFF2C2538),
    ringCore: Color(0xFFD4BFEA),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      primaryBorder: l(primaryBorder, other.primaryBorder),
      border: l(border, other.border),
      emptySlot: l(emptySlot, other.emptySlot),
      moodInk: l(moodInk, other.moodInk),
      danger: l(danger, other.danger),
      tabBar: l(tabBar, other.tabBar),
      segment: l(segment, other.segment),
      divider: l(divider, other.divider),
      primaryDivider: l(primaryDivider, other.primaryDivider),
      insight: l(insight, other.insight),
      insightInk: l(insightInk, other.insightInk),
      ringOuter: l(ringOuter, other.ringOuter),
      ringInner: l(ringInner, other.ringInner),
      ringCore: l(ringCore, other.ringCore),
    );
  }
}

/// Ruh hali renkleri (1 = Zor … 5 = Harika). Figma "03 · Ruh halini kaydet" ekranındaki daireler.
/// Pastel tonlar her iki temada da aynı kalır; yüz çizgisi her zaman `moodInk`.
const Map<int, Color> moodColors = {
  1: Color(0xFFF0D6DE),
  2: Color(0xFFF6D8BD),
  3: Color(0xFFF3E8B9),
  4: Color(0xFFD8C7EB),
  5: Color(0xFFDCE8D3),
};

/// Her widget'ta `context.colors.primary` yazabilmek için kısayol.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
