import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/app.dart';
import 'package:moodify/data/database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Aynı gezinti, küçük telefon ekranında ve büyütülmüş yazıyla (taşma kontrolü).
/// (Ayrı dosyada: her test dosyası kendi temiz ortamında çalışır.)
void main() {
  setUp(() async {
    await AppDatabase.resetForTests();
    AppDatabase.overridePath = inMemoryDatabasePath;
  });

  /// Veritabanı gerçek bir dosya/IO işi yaptığı için "gerçek zamanda" bekleriz (runAsync).
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Veritabanı işi bitip `finder` ekranda görünene kadar bekle (en fazla ~10 sn gerçek zaman).
  /// pumpAndSettle burada işe yaramaz: yükleme simgesi döndükçe "animasyon bitmedi" sayar.
  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) {
        await tester.pump(const Duration(milliseconds: 500)); // geçiş animasyonları bitsin
        return;
      }
    }
    fail('Ekranda görünmedi: $finder');
  }

  /// Dokunmadan önce hedefi görünür alana kaydır (küçük ekranlarda butonlar aşağıda kalabilir)
  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  testWidgets('küçük ekran + büyük yazı: tüm ekranlar taşmadan çizilir', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920); // küçük telefon: 360×640
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3; // büyütülmüş yazı
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MoodifyApp());
    await settle(tester);
    await tapOn(tester, find.text('Atla'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Başlayalım'));
    await settle(tester);
    await tester.pumpAndSettle();

    // Google butonu küçük ekranda da görünür (taşma olursa test zaten düşer)
    expect(find.bySemanticsLabel('Google ile devam et'), findsOneWidget);

    // Üye ol: isim, e-posta, şifre, şifre tekrar
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Deniz');
    await tester.enterText(fields.at(1), 'deniz@ornek.com');
    await tester.enterText(fields.at(2), 'gizli123!');
    await tester.enterText(fields.at(3), 'gizli123!');
    await tapOn(tester, find.text('Hesabımı oluştur'));
    await waitFor(tester, find.text('Merhaba, Deniz'));

    // Profil → demo verisi yükle → onayla
    await tapOn(tester, find.text('Profil'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Demo verisi yükle (60 gün)'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Yükle'));
    await waitFor(tester, find.text('60 günlük demo verisi yüklendi.'));
    expect(find.textContaining(RegExp(r'^\d+ kayıt$')), findsWidgets);

    // Koyu tema
    await tapOn(tester, find.text('Görünüm'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Koyu'));
    await tester.pumpAndSettle();

    // İstatistikler: Hafta / Ay / Yıl
    await tapOn(tester, find.text('İstatistikler').last);
    await tester.pumpAndSettle();
    expect(find.text('Ruh halinin ritmi'), findsOneWidget);
    await tapOn(tester, find.text('Ay'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Yıl'));
    await tester.pumpAndSettle();
    expect(find.textContaining('piksellerin'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel('Önceki dönem'));
    await tester.pumpAndSettle();

    // Günlüğüm: liste, arama, takvim
    await tapOn(tester, find.text('Günlüğüm').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kahve');
    await tester.pumpAndSettle();
    await tapOn(tester, find.bySemanticsLabel('Takvim görünümü'));
    await tester.pumpAndSettle();
    // Demo bugünü boş bırakır; ayın 1'inde bu ayda henüz kayıt olmaz
    if (DateTime.now().day > 1) expect(find.text('Bu ay kayıt yok'), findsNothing);

    // Ana Sayfa → bugünün kaydı (demo bugünü boş bırakır)
    await tapOn(tester, find.text('Ana Sayfa'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Ruh halimi kaydet'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.bySemanticsLabel('Harika, 5 / 5'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Kaydımı kaydet'));
    await waitFor(tester, find.textContaining('“Harika” hissettin'));
    expect(find.text('Kaydımı düzenle'), findsOneWidget);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
