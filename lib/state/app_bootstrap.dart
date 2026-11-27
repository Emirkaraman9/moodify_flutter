import 'package:flutter/foundation.dart';

import '../data/database.dart';
import '../services/notification_service.dart';
import 'auth_store.dart';
import 'entries_store.dart';
import 'lock_store.dart';
import 'settings_store.dart';

enum BootState { loading, ready, error }

/// Uygulama açılışı: veritabanını açar (gerekirse tabloları oluşturur), ayarları ve kayıtları
/// belleğe yükler, kayıtlı oturum varsa o kullanıcının kayıtlarını getirir. Ekran bu bitene kadar açılış görselini gösterir.
///
/// Neden ayrı bir sınıf? Açılış işi widget'tan bağımsızdır; widget sadece durumu okur.
/// Böylece widget her yeniden çizildiğinde açılış tekrar tetiklenmez.
class AppBootstrap extends ChangeNotifier {
  AppBootstrap(this.settings, this.auth, this.entries, this.lock);

  final SettingsStore settings;
  final AuthStore auth;
  final EntriesStore entries;
  final LockStore lock;

  BootState state = BootState.loading;
  String? error;

  Future<void> start() async {
    state = BootState.loading;
    error = null;
    notifyListeners();
    try {
      await AppDatabase.instance;
      await settings.hydrate();
      await auth.restore(); // kayıtları da (giriş yapan kullanıcınınkileri) yükler
      if (entries.status == LoadStatus.error) throw Exception(entries.error ?? 'Veriler yüklenemedi');
      // Bildirim eklentisini hazırla (hata verirse uygulama yine açılsın)
      await NotificationService.init().catchError((_) {});
      state = BootState.ready;
      // Kilit açıksa: içerik görünmeden önce kilitle ve doğrulama iste
      if (settings.lockEnabled) {
        lock.lock();
        lock.unlock();
      }
    } catch (e) {
      state = BootState.error;
      error = '$e';
    }
    notifyListeners();
  }
}
