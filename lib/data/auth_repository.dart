import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../l10n/tr.dart';
import 'database.dart';
import 'models.dart';

/// Hesap işlemlerinde kullanıcıya gösterilecek hata (mesajı ekranda olduğu gibi yazılır).
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Hesaplar tamamen cihazda, `users` tablosunda durur.
///
/// Şifre neden düz yazılmaz? Biri veritabanı dosyasını ele geçirse bile şifreyi okuyamasın diye.
/// Şifreyi "tuz" (her kullanıcıya özel rastgele bayt) ile karıştırıp PBKDF2 ile binlerce kez
/// hash'liyoruz. Girişte aynı işlemi tekrar yapıp sonucu karşılaştırırız; şifrenin kendisi hiç saklanmaz.
class AuthRepository {
  const AuthRepository();

  static const _iterations = 10000;
  static const _keyLength = 32;

  /// E-postayı karşılaştırmaya uygun hâle getirir: boşluksuz, küçük harf.
  static String normalizeEmail(String email) => email.trim().toLowerCase();

  Future<User> register({required String name, required String email, required String password}) async {
    final db = await AppDatabase.instance;
    final cleanEmail = normalizeEmail(email);
    final salt = _randomSalt();
    final hash = hashPassword(password, salt);
    final now = DateTime.now().toUtc().toIso8601String();

    return db.transaction((tx) async {
      final taken = await tx.rawQuery('SELECT 1 FROM users WHERE email = ?', [cleanEmail]);
      if (taken.isNotEmpty) throw AuthException(Tr.auth.errorEmailTaken);

      final id = await tx.rawInsert(
        'INSERT INTO users (name, email, password_hash, salt, created_at) VALUES (?, ?, ?, ?, ?)',
        [name.trim(), cleanEmail, hash, base64Encode(salt), now],
      );
      // Hesap sisteminden önce girilmiş kayıtlar kaybolmasın: ilk açılan hesaba geçer.
      await tx.rawUpdate('UPDATE entries SET user_id = ? WHERE user_id IS NULL', [id]);
      return User(id: id, name: name.trim(), email: cleanEmail);
    });
  }

  /// Bilgiler doğruysa kullanıcıyı döner, değilse null.
  Future<User?> login(String email, String password) async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('SELECT * FROM users WHERE email = ?', [normalizeEmail(email)]);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final hash = hashPassword(password, base64Decode(row['salt'] as String));
    return _sameText(hash, row['password_hash'] as String) ? User.fromRow(row) : null;
  }

  Future<User?> getById(int id) async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('SELECT id, name, email FROM users WHERE id = ?', [id]);
    return rows.isEmpty ? null : User.fromRow(rows.first);
  }

  Future<void> updateName(int id, String name) async {
    final db = await AppDatabase.instance;
    await db.rawUpdate('UPDATE users SET name = ? WHERE id = ?', [name.trim(), id]);
  }

  /// Hesabı ve (CASCADE ile) ona ait tüm kayıtları siler.
  Future<void> delete(int id) async {
    final db = await AppDatabase.instance;
    await db.rawDelete('DELETE FROM users WHERE id = ?', [id]);
  }

  /// PBKDF2-HMAC-SHA256: şifre + tuz → 32 baytlık anahtar (base64 metin olarak).
  static String hashPassword(String password, List<int> salt, {int iterations = _iterations}) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final out = BytesBuilder();
    for (var block = 1; out.length < _keyLength; block++) {
      // U1 = HMAC(tuz + blok numarası), U2 = HMAC(U1) … sonuç = hepsinin XOR'u
      var u = hmac.convert([...salt, block >> 24 & 0xff, block >> 16 & 0xff, block >> 8 & 0xff, block & 0xff]).bytes;
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      out.add(t);
    }
    return base64Encode(out.toBytes().sublist(0, _keyLength));
  }

  static List<int> _randomSalt() {
    final r = Random.secure();
    return List<int>.generate(16, (_) => r.nextInt(256));
  }

  /// Karşılaştırma süresi, metinlerin ne kadar benzediğine göre değişmesin (zamanlama saldırısına karşı).
  static bool _sameText(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
