import 'database.dart';
import 'models.dart';

/// "Repository" = veritabanıyla konuşan tek yer. Ekranlar SQL bilmez, sadece bu fonksiyonları çağırır.
/// Böylece SQL değişirse ekranlara dokunmayız.
class EntriesRepository {
  const EntriesRepository();

  static const _selectWithTags = '''
    SELECT e.*, GROUP_CONCAT(et.tag_id) AS tag_ids
    FROM entries e
    LEFT JOIN entry_tags et ON et.entry_id = e.id
  ''';

  static String? _clean(String? s) {
    final t = s?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  /// Bir kullanıcının tüm kayıtları, en yeni tarih önce.
  /// (Kişisel günlükte birkaç yıllık veri bile birkaç bin satırdır.)
  Future<List<Entry>> getAll(int userId) async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('$_selectWithTags WHERE e.user_id = ? GROUP BY e.id ORDER BY e.date DESC', [userId]);
    return rows.map(Entry.fromRow).toList();
  }

  Future<Entry?> getById(int id) async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('$_selectWithTags WHERE e.id = ? GROUP BY e.id', [id]);
    return rows.isEmpty ? null : Entry.fromRow(rows.first);
  }

  /// Kaydet: kullanıcının o tarihte kaydı varsa günceller, yoksa yenisini ekler (kullanıcı + tarih UNIQUE).
  /// `id` verilirse (düzenleme) ve tarih değiştirildiyse, o kayıt yeni tarihe taşınır.
  /// Hepsi tek "transaction" içinde: ya tamamı yazılır ya hiçbiri — yarım kayıt kalmaz.
  Future<int> save(int userId, EntryInput input, {int? id}) async {
    final db = await AppDatabase.instance;
    final now = DateTime.now().toUtc().toIso8601String();

    return db.transaction((tx) async {
      final existing = await tx.rawQuery('SELECT id FROM entries WHERE user_id = ? AND date = ?', [userId, input.date]);
      final existingId = existing.isEmpty ? null : existing.first['id'] as int;

      if (id != null && existingId != null && existingId != id) {
        // Düzenlenen kayıt, zaten kaydı olan bir güne taşınıyor: hedef gündeki eski kayıt yerini bırakır.
        await tx.rawDelete('DELETE FROM entries WHERE id = ?', [existingId]);
      }
      final targetId = id ?? existingId;

      int entryId;
      if (targetId != null) {
        await tx.rawUpdate('UPDATE entries SET date = ?, mood = ?, title = ?, note = ?, updated_at = ? WHERE id = ?', [
          input.date,
          input.mood,
          _clean(input.title),
          _clean(input.note),
          now,
          targetId,
        ]);
        entryId = targetId;
      } else {
        entryId = await tx.rawInsert(
          'INSERT INTO entries (user_id, date, mood, title, note, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
          [userId, input.date, input.mood, _clean(input.title), _clean(input.note), now, now],
        );
      }

      await tx.rawDelete('DELETE FROM entry_tags WHERE entry_id = ?', [entryId]);
      for (final tagId in input.tagIds) {
        await tx.rawInsert('INSERT OR IGNORE INTO entry_tags (entry_id, tag_id) VALUES (?, ?)', [entryId, tagId]);
      }
      return entryId;
    });
  }

  Future<void> delete(int id) async {
    final db = await AppDatabase.instance;
    await db.rawDelete('DELETE FROM entries WHERE id = ?', [id]);
  }

  /// Kullanıcının tüm kayıtlarını siler (etiket bağları CASCADE ile gider; hesap ve ayarlar kalır).
  Future<void> deleteAll(int userId) async {
    final db = await AppDatabase.instance;
    await db.rawDelete('DELETE FROM entries WHERE user_id = ?', [userId]);
  }

  /// Toplu ekleme (demo verisi). Tek transaction olduğu için 60 kayıt anında yazılır.
  Future<void> insertMany(int userId, List<EntryInput> items) async {
    final db = await AppDatabase.instance;
    await db.transaction((tx) async {
      for (final item in items) {
        final ts = '${item.date}T20:00:00.000Z';
        final id = await tx.rawInsert(
          'INSERT OR REPLACE INTO entries (user_id, date, mood, title, note, created_at, updated_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?)',
          [userId, item.date, item.mood, _clean(item.title), _clean(item.note), ts, ts],
        );
        for (final tagId in item.tagIds) {
          await tx.rawInsert('INSERT OR IGNORE INTO entry_tags (entry_id, tag_id) VALUES (?, ?)', [id, tagId]);
        }
      }
    });
  }
}

class TagsRepository {
  const TagsRepository();

  Future<List<Tag>> getAll() async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('SELECT * FROM tags ORDER BY id');
    return rows.map(Tag.fromRow).toList();
  }
}

/// Ayarlar basit anahtar → metin çiftleri olarak saklanır.
class SettingsRepository {
  const SettingsRepository();

  Future<Map<String, String>> getAll() async {
    final db = await AppDatabase.instance;
    final rows = await db.rawQuery('SELECT key, value FROM settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  Future<void> set(String key, String value) async {
    final db = await AppDatabase.instance;
    await db.rawInsert(
      'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value',
      [key, value],
    );
  }

  Future<void> remove(String key) async {
    final db = await AppDatabase.instance;
    await db.rawDelete('DELETE FROM settings WHERE key = ?', [key]);
  }

  /// Tüm ayarları siler (testlerde kullanılır).
  Future<void> deleteAll() async {
    final db = await AppDatabase.instance;
    await db.execute('DELETE FROM settings');
  }
}
