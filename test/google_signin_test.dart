import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/data/auth_repository.dart';
import 'package:moodify/data/database.dart';
import 'package:moodify/services/google_auth.dart';
import 'package:moodify/state/auth_store.dart';
import 'package:moodify/state/entries_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Gerçek Google penceresi açmaz: sıradaki cevabı döner.
class FakeGoogle implements GoogleAuth {
  GoogleProfile? next;
  GoogleAuthException? error;
  int signOuts = 0;

  @override
  Future<GoogleProfile?> signIn() async {
    if (error != null) throw error!;
    return next;
  }

  @override
  Future<void> signOut() async => signOuts++;
}

void main() {
  late FakeGoogle google;
  late AuthStore store;

  setUp(() async {
    await AppDatabase.resetForTests();
    AppDatabase.overridePath = inMemoryDatabasePath;
    google = FakeGoogle();
    store = AuthStore(EntriesStore(), googleAuth: google);
  });

  test('yeni Google hesabı: hesap açılır ve giriş yapılır', () async {
    google.next = const GoogleProfile(email: 'Ayse@Gmail.com', name: 'Ayşe Yılmaz');
    expect(await store.signInWithGoogle(), isTrue);
    expect(store.user?.email, 'ayse@gmail.com');
    expect(store.user?.name, 'Ayşe Yılmaz');
  });

  test('aynı e-postayla şifreli hesap varsa ona girilir, yeni hesap açılmaz', () async {
    final existing = await const AuthRepository().register(
      name: 'Deniz',
      email: 'deniz@gmail.com',
      password: 'gizli123!',
    );
    google.next = const GoogleProfile(email: 'deniz@gmail.com', name: 'Deniz K.');
    await store.signInWithGoogle();
    expect(store.user?.id, existing.id);
    expect(store.user?.name, 'Deniz'); // mevcut isim korunur
    // eski şifre hâlâ çalışır
    expect(await const AuthRepository().login('deniz@gmail.com', 'gizli123!'), isNotNull);
  });

  test('ikinci Google girişi aynı hesabı açar', () async {
    google.next = const GoogleProfile(email: 'ece@gmail.com', name: 'Ece');
    await store.signInWithGoogle();
    final firstId = store.user!.id;
    await store.logout();
    expect(google.signOuts, 1);
    await store.signInWithGoogle();
    expect(store.user!.id, firstId);
  });

  test('pencere kapatılırsa giriş yapılmaz, hata da yok', () async {
    google.next = null;
    expect(await store.signInWithGoogle(), isFalse);
    expect(store.isSignedIn, isFalse);
  });

  test('Google hatası ekranda gösterilecek AuthException olur', () async {
    google.error = const GoogleAuthException('ayar yok');
    expect(
      () => store.signInWithGoogle(),
      throwsA(isA<AuthException>().having((e) => e.message, 'message', 'ayar yok')),
    );
  });

  test('Google ile açılan hesaba şifreyle tahmin edilerek girilemez', () async {
    google.next = const GoogleProfile(email: 'mert@gmail.com', name: 'Mert');
    await store.signInWithGoogle();
    expect(await const AuthRepository().login('mert@gmail.com', ''), isNull);
    expect(await const AuthRepository().login('mert@gmail.com', 'gizli123!'), isNull);
  });
}
