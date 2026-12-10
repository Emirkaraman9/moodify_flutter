import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/app.dart';
import 'package:moodify/data/database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Duman testi (smoke test): ilk ekran onboarding mi, ardından üye olunup Ana Sayfa'ya
/// geçiliyor mu, çıkış yapıp yanlış/doğru şifreyle tekrar giriş çalışıyor mu?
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

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) {
        await tester.pump(const Duration(milliseconds: 500));
        return;
      }
    }
    fail('Ekranda görünmedi: $finder');
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  testWidgets('onboarding → üye ol → Ana Sayfa → çıkış → giriş', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532); // telefon ekranı boyutu
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MoodifyApp());
    await settle(tester);
    expect(find.text('Kendine kulak ver.'), findsOneWidget);

    // "Atla" → son sayfa → "Başlayalım" → hesap ekranı
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();
    expect(find.text('Her gün hatırlatalım mı?'), findsOneWidget);
    await tester.tap(find.text('Başlayalım'));
    await waitFor(tester, find.text('Hesabını oluştur.'));

    // Şifreler aynı değil → hata, hesap açılmaz
    var fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Deniz');
    await tester.enterText(fields.at(1), 'deniz@ornek.com');
    await tester.enterText(fields.at(2), 'gizli123!');
    await tester.enterText(fields.at(3), 'gizli999');
    await tapOn(tester, find.text('Hesabımı oluştur'));
    await waitFor(tester, find.text('Şifreler birbiriyle aynı değil.'));

    await tester.enterText(fields.at(3), 'gizli123!');
    await tapOn(tester, find.text('Hesabımı oluştur'));
    await waitFor(tester, find.text('Merhaba, Deniz'));
    expect(find.text('İstatistikler'), findsOneWidget); // alt sekme çubuğu

    // Profil: isim + e-posta görünür → Çıkış yap → onayla
    await tapOn(tester, find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('deniz@ornek.com'), findsWidgets);
    await tapOn(tester, find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Çıkış yap').last); // onay penceresindeki buton
    await waitFor(tester, find.text('Hesabını oluştur.'));

    // Giriş yap sekmesi: yanlış şifre → hata, doğru şifre → Ana Sayfa
    await tapOn(tester, find.text('Giriş yap').first);
    await tester.pumpAndSettle();
    expect(find.text('Tekrar hoş geldin.'), findsOneWidget);
    fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Deniz@Ornek.com');
    await tester.enterText(fields.at(1), 'yanlis1');
    await tapOn(tester, find.text('Giriş yap').last);
    await waitFor(tester, find.text('E-posta ya da şifre hatalı.'));

    await tester.enterText(fields.at(1), 'gizli123!');
    await tapOn(tester, find.text('Giriş yap').last);
    await waitFor(tester, find.text('Merhaba, Deniz'));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
