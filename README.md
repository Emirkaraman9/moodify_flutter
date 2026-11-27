# Moodify

Kişisel ruh hali günlüğü. Flutter (Dart) ile yazıldı; tüm veriler cihazda (SQLite) tutulur.
Hesap, sunucu ya da reklam yok. Moodify bir sağlık uygulaması değildir; teşhis koymaz.

## VS Code'da çalıştırma

1. VS Code'da **File → Open Folder…** ile bu klasörü (`moodify_flutter`) aç.
   Dart ve Flutter eklentileri yoksa VS Code kurmayı önerir (`.vscode/extensions.json`).
2. Sol menüde **Run and Debug** (ya da `Ctrl+Shift+D`) → üstteki listeden bir seçenek seç:
   - **Moodify (Windows)**: bilgisayarda telefon boyutunda bir pencerede açılır.
   - **Moodify (telefon / emülatör)**: USB ile bağlı Android telefonda ya da emülatörde açılır.
     Sağ alttaki durum çubuğundan cihaz seçilir.
3. **F5**'e bas. Kodu değiştirip kaydedince uygulama yeniden başlamadan güncellenir (hot reload).

Terminalden çalıştırmak istersen:

```
flutter pub get
flutter run -d windows
```

### Gerekenler

- **Windows'ta çalıştırmak için:** Windows *Geliştirici Modu* açık olmalı
  (Ayarlar → Sistem → Geliştiriciler için → Geliştirici Modu). Flutter eklentileri bunu istiyor.
- **Android telefon / emülatör için:** Android Studio kurulmalı (Android SDK onunla gelir).
  Sonra `flutter doctor --android-licenses` komutuyla lisanslar kabul edilir.

## Testler

```
flutter test
```

- `test/stats_test.dart`: istatistik, tarih, demo veri, dışa aktarma ve haftalık özet hesapları
- `test/database_test.dart`: SQLite kayıt/güncelleme/silme, varsayılan etiketler, ayarlar
- `test/widget_test.dart`: ilk açılış → onboarding → Ana Sayfa
- `test/screens_test.dart`: demo verisiyle tüm sekmeler, Hafta/Ay/Yıl, takvim, arama, koyu tema, kayıt ekleme
- `test/small_screen_test.dart`: aynı gezinti küçük telefon ekranında ve büyütülmüş yazıyla (taşma kontrolü)

## Klasör düzeni

```
lib/
  main.dart            giriş noktası
  app.dart             tema, store'lar (provider), açılış ve kilit katmanı
  navigation.dart      ekranlar arası geçişler, alt sekme kontrolü
  theme/               Figma renkleri, yazı tipleri (Lora + DM Sans), boşluklar
  l10n/tr.dart         uygulamadaki TÜM Türkçe metinler
  data/                SQLite veritabanı, modeller, repository'ler
  services/            istatistik, demo veri, bildirim, kilit, dışa aktarma, haftalık özet
  state/               ChangeNotifier store'ları (ayarlar, kayıtlar, kilit, açılış)
  widgets/             tekrar kullanılan arayüz parçaları (ui/ = temel parçalar)
  screens/             ekranlar
assets/
  icons/               Figma'dan alınan SVG ikonlar
  fonts/               Lora ve DM Sans
  images/              uygulama simgesi ve açılış görseli
```

## Özellikler

- Onboarding (3 sayfa): isteğe bağlı isim ve günlük hatırlatma saati
- Ana Sayfa: bugünün kaydı, hızlı ruh hali seçimi, son 7 gün, seri, son kayıtlar
- Kayıt ekle/düzenle: tarih, 5'li ruh hali, 9 etiket, başlık ve not (2.000 karakter);
  kaydedilmemiş değişiklikle çıkarken onay
- Günlüğüm: filtre (tümü / ruh halleri / günlükler), arama, aylara göre liste, aylık takvim
- İstatistikler: Hafta / Ay / Yıl; ortalama, ruh hali ritmi, haftalık özet, duygu dağılımı,
  gün ortalamaları, etiket etkisi, sık kelimeler, yıl pikselleri
- Profil: isim, günlük hatırlatıcı, uygulama kilidi (parmak izi / Face ID / Windows Hello),
  JSON/CSV dışa aktarma, açık/koyu/sistem tema, 60 günlük demo verisi, tüm verileri silme

## Kullanılan paketler

| Paket | Ne için |
| --- | --- |
| `provider` | Store'ları ekranlara dağıtmak (durum yönetimi) |
| `sqflite`, `sqflite_common_ffi` | Cihaz içi SQLite (telefon / bilgisayar) |
| `flutter_svg` | Figma SVG ikonları |
| `fl_chart` | Çizgi, halka ve çubuk grafikler |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | Günlük yerel hatırlatıcı |
| `local_auth` | Uygulama kilidi |
| `share_plus`, `path_provider` | Dışa aktarılan dosyayı paylaşmak / kaydetmek |

## Notlar

- Hatırlatıcı bildirimleri yalnızca Android ve iOS'ta çalışır. Windows'ta ayar kaydedilir ama bildirim gelmez.
- Windows'ta dışa aktarılan dosya **İndirilenler** klasörüne kaydedilir. Telefonda paylaşım menüsü açılır.
- Haftalık özet şimdilik cihaz içinde üretilen bir "deneme" özetidir. Hiçbir veri dışarı gönderilmez.
