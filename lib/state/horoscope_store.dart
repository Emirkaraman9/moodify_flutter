import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../data/entries_repository.dart';
import '../services/horoscope_service.dart';

enum HoroscopeStatus { idle, loading, ready, error }

/// Bir dönemin (günlük/haftalık/aylık) ekrandaki durumu
class HoroscopeSlot {
  const HoroscopeSlot(this.status, [this.horoscope, this.periodKey]);

  final HoroscopeStatus status;
  final Horoscope? horoscope;

  /// Hangi gün/hafta/aya ait (gece yarısı geçince yorum yenilensin diye)
  final String? periodKey;
}

/// Burç yorumları: kullanıcının burcu + internetten gelen yorumların önbelleği.
///
/// - Burç her hesap için ayrı saklanır (`settings` tablosunda `zodiac.<kullanıcıId>`).
/// - İndirilen yorum `settings` tablosuna da yazılır; aynı gün/hafta/ay içinde tekrar istek atılmaz,
///   internet yokken de son yorum görünür.
class HoroscopeStore extends ChangeNotifier {
  HoroscopeStore({HoroscopeService? service, SettingsRepository settingsRepo = const SettingsRepository(), this.clock})
    : _service = service ?? HoroscopeService(),
      _settings = settingsRepo;

  final HoroscopeService _service;
  final SettingsRepository _settings;

  /// Testlerde "bugün"ü sabitlemek için
  final DateTime Function()? clock;

  DateTime get _now => clock?.call() ?? DateTime.now();

  int? _userId;
  ZodiacSign? sign;
  final Map<HoroscopePeriod, HoroscopeSlot> _slots = {};

  HoroscopeSlot slot(HoroscopePeriod p) => _slots[p] ?? const HoroscopeSlot(HoroscopeStatus.idle);

  static String signKey(int userId) => 'zodiac.$userId';
  static String _cacheKey(ZodiacSign s, HoroscopePeriod p) => 'horoscope.${s.name}.${p.name}';

  /// Giriş yapan kullanıcı değişince (AuthStore'dan) çağrılır.
  Future<void> bindUser(int? userId) async {
    if (userId == _userId) return;
    _userId = userId;
    // ProxyProvider.update içinden çağrılır; dinleyicileri aynı karede uyarmamak için bir tur bekle
    await Future<void>.value();
    if (_userId != userId) return;
    sign = null;
    _slots.clear();
    if (userId != null) {
      sign = ZodiacSign.parse((await _settings.getAll())[signKey(userId)]);
      if (_userId != userId) return; // bu arada başka kullanıcıya geçildi
    }
    notifyListeners();
    if (sign != null) await ensure(HoroscopePeriod.daily);
  }

  Future<void> setSign(ZodiacSign? value) async {
    final id = _userId;
    if (id == null || value == sign) return;
    sign = value;
    _slots.clear();
    notifyListeners();
    if (value == null) {
      await _settings.remove(signKey(id));
    } else {
      await _settings.set(signKey(id), value.name);
      await ensure(HoroscopePeriod.daily);
    }
  }

  /// Yorum hazır değilse getirir: önce önbellek, yoksa internet. Zaten yükleniyorsa bir şey yapmaz.
  Future<void> ensure(HoroscopePeriod p, {bool retry = false}) async {
    final s = sign;
    if (s == null) return;
    final periodKey = horoscopePeriodKey(p, _now);
    final current = slot(p);
    final samePeriod = current.periodKey == periodKey;
    if (current.status == HoroscopeStatus.loading) return;
    if (current.status == HoroscopeStatus.ready && samePeriod) return;
    if (current.status == HoroscopeStatus.error && samePeriod && !retry) return;

    _slots[p] = HoroscopeSlot(HoroscopeStatus.loading, null, periodKey);
    notifyListeners();

    Horoscope? cached;
    try {
      final raw = (await _settings.getAll())[_cacheKey(s, p)];
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        if (j['period'] == periodKey) cached = Horoscope.fromJson(j);
      }
    } catch (_) {
      // bozuk önbellek → internetten yeniden al
    }

    // Çevrilmiş önbellek varsa onu kullan; çevrilmemişse tekrar çevirmeyi dene
    if (cached != null && cached.translated) {
      if (sign == s) _slots[p] = HoroscopeSlot(HoroscopeStatus.ready, cached, periodKey);
      notifyListeners();
      return;
    }

    try {
      final fresh = await _service.fetch(s, p);
      if (sign != s) return; // bu arada burç değiştirildi
      _slots[p] = HoroscopeSlot(HoroscopeStatus.ready, fresh, periodKey);
      await _settings.set(_cacheKey(s, p), jsonEncode({'period': periodKey, ...fresh.toJson()}));
    } catch (_) {
      if (sign != s) return;
      // İnternet yok ama aynı dönemin İngilizce yorumu kayıtlıysa onu göster
      _slots[p] = cached != null
          ? HoroscopeSlot(HoroscopeStatus.ready, cached, periodKey)
          : HoroscopeSlot(HoroscopeStatus.error, null, periodKey);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }
}
