import 'package:flutter/foundation.dart';

import '../data/entries_repository.dart';
import '../theme/app_theme.dart';

/// Ayarlar (ChangeNotifier + SQLite).
///
/// `ChangeNotifier` nedir? İçindeki değer değişince `notifyListeners()` çağırırız; bu store'u
/// dinleyen (`context.watch<SettingsStore>()`) tüm widget'lar kendini yeniden çizer.
/// Her değişiklik arka planda `settings` tablosuna da yazılır; uygulama kapanıp açılınca korunur.
class SettingsStore extends ChangeNotifier {
  SettingsStore([this._repo = const SettingsRepository()]);

  final SettingsRepository _repo;

  static const defaultReminderTime = '21:00';

  /// Karşılama sayfaları bu cihazda bir kez gösterilir (isim artık hesapta tutulur → AuthStore)
  bool hasOnboarded = false;
  bool reminderEnabled = false;

  /// "HH:MM"
  String reminderTime = defaultReminderTime;
  bool lockEnabled = false;
  ThemePreference theme = ThemePreference.system;

  Future<void> hydrate() async {
    final raw = await _repo.getAll();
    hasOnboarded = raw['hasOnboarded'] == 'true';
    reminderEnabled = raw['reminderEnabled'] == 'true';
    reminderTime = (raw['reminderTime'] ?? '').isEmpty ? defaultReminderTime : raw['reminderTime']!;
    lockEnabled = raw['lockEnabled'] == 'true';
    theme = ThemePreference.parse(raw['theme']);
    notifyListeners();
  }

  /// Önce ekran anında güncellensin (notifyListeners), sonra veritabanına yazılsın.
  Future<void> _save(Map<String, String> values) async {
    notifyListeners();
    for (final e in values.entries) {
      await _repo.set(e.key, e.value);
    }
  }

  Future<void> setReminder({required bool enabled, String? time}) {
    reminderEnabled = enabled;
    if (time != null) reminderTime = time;
    return _save({'reminderEnabled': '$enabled', 'reminderTime': reminderTime});
  }

  Future<void> setLockEnabled(bool enabled) {
    lockEnabled = enabled;
    return _save({'lockEnabled': '$enabled'});
  }

  Future<void> setTheme(ThemePreference pref) {
    theme = pref;
    return _save({'theme': pref.name});
  }

  Future<void> completeOnboarding({required bool reminderOn, required String time}) {
    hasOnboarded = true;
    reminderEnabled = reminderOn;
    reminderTime = time;
    return _save({'hasOnboarded': 'true', 'reminderEnabled': '$reminderOn', 'reminderTime': time});
  }
}
