/// Boşluk ve köşe yuvarlaklığı token'ları (Figma ölçülerinden).
/// Figma'da ekran kenar boşluğu 24, kart içi boşluk 16–20.
class Spacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;

  /// Ekranın sağ/sol kenar boşluğu
  static const double screen = 24;
}

class Radii {
  /// Input alanları
  static const double input = 18;

  /// Butonlar
  static const double button = 16;

  /// Normal kartlar (haftalık şerit, günlük kartları)
  static const double card = 22;

  /// Büyük kahraman kart
  static const double hero = 26;

  /// Tam yuvarlak (çipler, daireler)
  static const double pill = 999;
}

/// Elemanların minimum dokunma alanı (erişilebilirlik: 44×44).
const double minTouch = 44;
