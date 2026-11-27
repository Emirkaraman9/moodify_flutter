import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/data/auth_repository.dart';
import 'package:moodify/data/database.dart';
import 'package:moodify/data/entries_repository.dart';
import 'package:moodify/data/models.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Veritabanı testleri: gerçek SQLite, ama dosya yerine bellekte (her test temiz başlar).
void main() {
  const entries = EntriesRepository();
  const tagsRepo = TagsRepository();
  const settings = SettingsRepository();
  const auth = AuthRepository();
  late int uid;

  setUp(() async {
    await AppDatabase.resetForTests();
    AppDatabase.overridePath = inMemoryDatabasePath;
    uid = (await auth.register(name: 'Deniz', email: 'deniz@ornek.com', password: 'gizli123')).id;
  });

  test('ilk açılışta 9 varsayılan etiket oluşur', () async {
    final tags = await tagsRepo.getAll();
    expect(tags.length, 9);
    expect(tags.first.name, 'Uyku iyi');
  });

  test('kaydet, etiketlerle oku, güncelle, sil', () async {
    final tags = await tagsRepo.getAll();
    final id = await entries.save(
      uid,
      EntryInput(date: '2026-11-17', mood: 4, note: '  not  ', tagIds: [tags[0].id, tags[2].id]),
    );

    var e = (await entries.getById(id))!;
    expect(e.mood, 4);
    expect(e.note, 'not'); // baştaki/sondaki boşluklar temizlenir
    expect(e.title, isNull); // boş başlık null kaydedilir
    expect(e.tagIds..sort(), [tags[0].id, tags[2].id]);

    // Aynı güne yeni kayıt → yenisi eklenmez, mevcut güncellenir (günde tek kayıt)
    final id2 = await entries.save(uid, EntryInput(date: '2026-11-17', mood: 2, tagIds: [tags[1].id]));
    expect(id2, id);
    e = (await entries.getById(id))!;
    expect(e.mood, 2);
    expect(e.tagIds, [tags[1].id]);
    expect((await entries.getAll(uid)).length, 1);

    await entries.delete(id);
    expect(await entries.getAll(uid), isEmpty);
  });

  test('düzenlenen kayıt dolu bir güne taşınırsa eski kayıt yerini bırakır', () async {
    final a = await entries.save(uid, const EntryInput(date: '2026-11-16', mood: 3));
    await entries.save(uid, const EntryInput(date: '2026-11-17', mood: 5));
    await entries.save(uid, const EntryInput(date: '2026-11-17', mood: 1), id: a);
    final all = await entries.getAll(uid);
    expect(all.length, 1);
    expect(all.single.id, a);
    expect(all.single.mood, 1);
  });

  test('ayarlar: yaz, üzerine yaz, sil', () async {
    await settings.set('userName', 'Deniz');
    await settings.set('userName', 'Ece');
    expect((await settings.getAll())['userName'], 'Ece');
    await settings.remove('userName');
    expect(await settings.getAll(), isEmpty);
  });

  group('hesaplar', () {
    test('şifre düz saklanmaz; doğru şifreyle giriş olur, yanlışla olmaz', () async {
      final db = await AppDatabase.instance;
      final row = (await db.rawQuery('SELECT * FROM users WHERE id = ?', [uid])).single;
      expect(row['password_hash'], isNot(contains('gizli123')));

      expect((await auth.login('  DENIZ@ornek.com ', 'gizli123'))?.id, uid); // büyük harf/boşluk fark etmez
      expect(await auth.login('deniz@ornek.com', 'gizli124'), isNull);
      expect(await auth.login('yok@ornek.com', 'gizli123'), isNull);
    });

    test('aynı e-postayla ikinci hesap açılamaz', () async {
      expect(
        () => auth.register(name: 'Başka', email: 'Deniz@Ornek.com', password: 'abcdef'),
        throwsA(isA<AuthException>()),
      );
    });

    test('her kullanıcı yalnızca kendi kayıtlarını görür; aynı güne ikisi de kayıt girebilir', () async {
      final ece = (await auth.register(name: 'Ece', email: 'ece@ornek.com', password: 'abcdef')).id;
      await entries.save(uid, const EntryInput(date: '2026-11-17', mood: 5));
      await entries.save(ece, const EntryInput(date: '2026-11-17', mood: 1));
      expect((await entries.getAll(uid)).single.mood, 5);
      expect((await entries.getAll(ece)).single.mood, 1);

      await entries.deleteAll(ece); // Ece'nin kayıtları gider, Deniz'inkiler kalır
      expect(await entries.getAll(ece), isEmpty);
      expect((await entries.getAll(uid)).length, 1);
    });

    test('hesap silinince o hesabın kayıtları ve etiket bağları da silinir', () async {
      final tags = await tagsRepo.getAll();
      await entries.save(uid, EntryInput(date: '2026-11-17', mood: 4, tagIds: [tags.first.id]));
      await auth.delete(uid);
      final db = await AppDatabase.instance;
      expect(await db.rawQuery('SELECT * FROM entries'), isEmpty);
      expect(await db.rawQuery('SELECT * FROM entry_tags'), isEmpty);
      expect(await auth.getById(uid), isNull);
    });

    test('PBKDF2 bilinen test vektörünü üretir (RFC 7914)', () {
      // PBKDF2-HMAC-SHA256("passwd", "salt", 1 tur) ilk 32 bayt = 55ac046e56e3089f…
      final out = AuthRepository.hashPassword('passwd', 'salt'.codeUnits, iterations: 1);
      expect(out, 'VawEblbjCJ/sFpHCJUS2BflBhSFt3gRl5oudV8INrLw=');
    });
  });

  test('eski sürüm (hesapsız) veritabanı güncellenir, kayıtlar ilk hesaba geçer', () async {
    await AppDatabase.resetForTests();
    final dir = await Directory.systemTemp.createTemp('moodify_migration');
    final path = p.join(dir.path, 'eski.db');

    // Sürüm 1 şemasıyla, hesap sistemi yokken girilmiş bir kayıt
    sqfliteFfiInit();
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE entries (id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL UNIQUE, '
            'mood INTEGER NOT NULL, title TEXT, note TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE tags (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE, '
            'icon TEXT NOT NULL, color TEXT NOT NULL, is_default INTEGER NOT NULL DEFAULT 0)',
          );
          await db.execute(
            'CREATE TABLE entry_tags (entry_id INTEGER NOT NULL REFERENCES entries(id) ON DELETE CASCADE, '
            'tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE, PRIMARY KEY (entry_id, tag_id))',
          );
          await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY NOT NULL, value TEXT NOT NULL)');
          await db.execute("INSERT INTO tags (name, icon, color) VALUES ('Spor', 'run', '#DCE8D3')");
          await db.execute(
            "INSERT INTO entries (date, mood, note, created_at, updated_at) "
            "VALUES ('2026-11-01', 4, 'eski not', 'x', 'x')",
          );
          await db.execute('INSERT INTO entry_tags VALUES (1, 1)');
        },
      ),
    );
    await old.close();

    AppDatabase.overridePath = path;
    final first = await auth.register(name: 'İlk', email: 'ilk@ornek.com', password: 'abcdef');
    final moved = await entries.getAll(first.id);
    expect(moved.single.note, 'eski not');
    expect(moved.single.tagIds, [1]); // etiket bağı da korunur

    await AppDatabase.resetForTests();
    await dir.delete(recursive: true);
  });
}
