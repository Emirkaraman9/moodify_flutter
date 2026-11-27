import 'package:flutter/foundation.dart';

import '../data/entries_repository.dart';
import '../data/models.dart';
import '../services/demo_data.dart';

enum LoadStatus { idle, loading, ready, error }

/// Kayıtlar ve etiketler.
/// Tüm kayıtları bellekte tutuyoruz: kişisel günlükte veri küçüktür ve böylece
/// Ana sayfa, Günlüğüm, Takvim ve İstatistikler aynı veriyi anında paylaşır.
/// Her değişiklikten sonra listeyi veritabanından yeniden okuruz (tek doğru kaynak = SQLite).
/// Sadece giriş yapmış kullanıcının kayıtları yüklenir (`load(userId)`); çıkışta liste boşalır.
class EntriesStore extends ChangeNotifier {
  EntriesStore({EntriesRepository entries = const EntriesRepository(), TagsRepository tags = const TagsRepository()})
    : _entriesRepo = entries,
      _tagsRepo = tags;

  final EntriesRepository _entriesRepo;
  final TagsRepository _tagsRepo;

  LoadStatus status = LoadStatus.idle;
  String? error;
  List<Entry> entries = const [];
  List<Tag> tags = const [];

  /// Kayıtları gösterilen kullanıcı (çıkış yapılmışsa null)
  int? userId;

  int get _uid => userId ?? (throw StateError('Giriş yapılmadan kayıt işlemi yapılamaz'));

  Entry? byId(int id) {
    for (final e in entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  Entry? byDate(String date) {
    for (final e in entries) {
      if (e.date == date) return e;
    }
    return null;
  }

  Future<void> _refresh() async {
    tags = await _tagsRepo.getAll();
    final uid = userId;
    entries = uid == null ? const [] : await _entriesRepo.getAll(uid);
    status = LoadStatus.ready;
    error = null;
    notifyListeners();
  }

  Future<void> load(int? forUser) async {
    userId = forUser;
    status = LoadStatus.loading;
    error = null;
    notifyListeners();
    try {
      await _refresh();
    } catch (e) {
      status = LoadStatus.error;
      error = '$e';
      notifyListeners();
    }
  }

  /// Hata ekranındaki "Tekrar dene" için: aynı kullanıcıyla yeniden yükle.
  Future<void> reload() => load(userId);

  Future<int> save(EntryInput input, {int? id}) async {
    final newId = await _entriesRepo.save(_uid, input, id: id);
    await _refresh();
    return newId;
  }

  Future<void> remove(int id) async {
    await _entriesRepo.delete(id);
    await _refresh();
  }

  Future<void> loadDemo({int days = 60}) async {
    await _entriesRepo.deleteAll(_uid);
    await _entriesRepo.insertMany(_uid, generateDemoEntries(tags, days: days));
    await _refresh();
  }

  Future<void> clearAll() async {
    await _entriesRepo.deleteAll(_uid);
    await _refresh();
  }
}
