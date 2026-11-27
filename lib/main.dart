import 'package:flutter/material.dart';

import 'app.dart';

/// Uygulamanın giriş noktası.
///
/// Klasör düzeni:
///   lib/theme      → renkler, yazı tipleri, boşluklar (Figma token'ları)
///   lib/l10n       → tüm Türkçe metinler
///   lib/data       → SQLite veritabanı, modeller, repository'ler
///   lib/services   → istatistik hesapları, demo veri, bildirim, kilit, dışa aktarma
///   lib/state      → ChangeNotifier store'ları (provider ile ekranlara dağıtılır)
///   lib/widgets    → tekrar kullanılan arayüz parçaları
///   lib/screens    → ekranlar
void main() {
  // Eklentiler (SQLite, bildirim …) runApp'ten önce hazır olsun
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MoodifyApp());
}
