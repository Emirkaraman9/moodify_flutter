import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Veritabanı bağlantısı (tamamen cihaz içi, internet yok).
///
/// "Migration" nedir? Uygulama güncellendikçe tablo yapısı değişebilir. Her değişikliği
/// numaralı bir adım olarak yazarız; SQLite hangi adıma kadar uygulandığını `version`
/// alanında tutar. Böylece eski sürümden gelen kullanıcının verisi silinmeden güncellenir.

const _dbName = 'moodify.db';

/// Spec'teki varsayılan etiketler. icon = ileride ikon eşlemesi için anahtar, color = çip vurgusu.
const defaultTags = [
  (name: 'Uyku iyi', icon: 'moon', color: '#D8C7EB'),
  (name: 'Uyku kötü', icon: 'moon-off', color: '#F0D6DE'),
  (name: 'Spor', icon: 'run', color: '#DCE8D3'),
  (name: 'Okul/İş', icon: 'briefcase', color: '#F3E8B9'),
  (name: 'Arkadaşlar', icon: 'people', color: '#ECE4F7'),
  (name: 'Aile', icon: 'home', color: '#F6D8BD'),
  (name: 'Kahve', icon: 'coffee', color: '#F6D8BD'),
  (name: 'Dışarı çıktım', icon: 'sun', color: '#DCE8D3'),
  (name: 'Ekran süresi fazla', icon: 'phone', color: '#F0D6DE'),
];

/// Sıra önemli: 1. eleman = sürüm 1'e geçiş, 2. eleman = sürüm 2'ye geçiş …
final List<Future<void> Function(Transaction tx)> _migrations = [
  // 1: ilk şema
  (tx) async {
    await tx.execute('''
      CREATE TABLE IF NOT EXISTS entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        date TEXT NOT NULL UNIQUE,
        mood INTEGER NOT NULL CHECK (mood BETWEEN 1 AND 5),
        title TEXT,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )''');
    await tx.execute('''
      CREATE TABLE IF NOT EXISTS tags (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0
      )''');
    await tx.execute('''
      CREATE TABLE IF NOT EXISTS entry_tags (
        entry_id INTEGER NOT NULL REFERENCES entries(id) ON DELETE CASCADE,
        tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
        PRIMARY KEY (entry_id, tag_id)
      )''');
    await tx.execute('''
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY NOT NULL,
        value TEXT NOT NULL
      )''');
    await tx.execute('CREATE INDEX IF NOT EXISTS idx_entries_date ON entries(date)');
    for (final t in defaultTags) {
      await tx.rawInsert('INSERT OR IGNORE INTO tags (name, icon, color, is_default) VALUES (?, ?, ?, 1)', [
        t.name,
        t.icon,
        t.color,
      ]);
    }
  },

  // 2: hesaplar. Her kayıt bir kullanıcıya ait; "günde tek kayıt" kuralı artık kullanıcı başına.
  (tx) async {
    await tx.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE COLLATE NOCASE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      )''');

    // SQLite'ta UNIQUE kuralı sonradan değiştirilemez → tabloyu yeni yapıyla kurup veriyi taşırız.
    // entries silinirken entry_tags'teki bağlar da (CASCADE) silineceği için önce onları kenara alırız.
    await tx.execute('CREATE TEMP TABLE entry_tags_backup AS SELECT * FROM entry_tags');
    await tx.execute('''
      CREATE TABLE entries_new (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
        date TEXT NOT NULL,
        mood INTEGER NOT NULL CHECK (mood BETWEEN 1 AND 5),
        title TEXT,
        note TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE (user_id, date)
      )''');
    // Hesap sisteminden önceki kayıtlar sahipsiz (user_id NULL) kalır; ilk açılan hesaba geçer.
    await tx.execute('''
      INSERT INTO entries_new (id, user_id, date, mood, title, note, created_at, updated_at)
      SELECT id, NULL, date, mood, title, note, created_at, updated_at FROM entries''');
    await tx.execute('DROP TABLE entries');
    await tx.execute('ALTER TABLE entries_new RENAME TO entries');
    await tx.execute('CREATE INDEX IF NOT EXISTS idx_entries_user_date ON entries(user_id, date)');
    await tx.execute('INSERT OR IGNORE INTO entry_tags SELECT * FROM entry_tags_backup');
    await tx.execute('DROP TABLE entry_tags_backup');
  },
];

class AppDatabase {
  AppDatabase._();

  static Future<Database>? _db;

  /// Testlerde gerçek dosya yerine bellekte veritabanı kullanmak için.
  @visibleForTesting
  static String? overridePath;

  /// Her yerden aynı bağlantıyı almak için. İlk çağrıda açar ve migration'ları uygular.
  static Future<Database> get instance {
    return _db ??= _open().catchError((Object e) {
      _db = null; // hata olursa "Tekrar dene" yeniden açmayı denesin
      throw e;
    });
  }

  static Future<Database> _open() async {
    // Windows/Linux/macOS masaüstünde SQLite, telefondaki gibi hazır gelmez;
    // "FFI" sürümü uygulamayla gelen SQLite kütüphanesini doğrudan kullanır.
    final DatabaseFactory factory;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    } else {
      factory = mobile.databaseFactory; // Android / iOS
    }

    final path = overridePath ?? p.join(await factory.getDatabasesPath(), _dbName);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _migrations.length,
        // foreign_keys: kayıt silinince etiket bağları da silinsin
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _migrate(db, 0, version),
        onUpgrade: _migrate,
      ),
    );
  }

  static Future<void> _migrate(Database db, int from, int to) async {
    for (var v = from; v < to; v++) {
      // Her adım tek "transaction": ya tamamı uygulanır ya hiçbiri — yarım tablo kalmaz.
      await db.transaction((tx) => _migrations[v](tx));
    }
  }

  /// Testlerde her testi temiz bir veritabanıyla başlatmak için.
  @visibleForTesting
  static Future<void> resetForTests() async {
    final db = await _db;
    await db?.close();
    _db = null;
  }
}
