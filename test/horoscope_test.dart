import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:moodify/data/entries_repository.dart';
import 'package:moodify/services/horoscope_service.dart';
import 'package:moodify/state/horoscope_store.dart';

/// Veritabanı yerine bellekte tutulan ayarlar
class FakeSettings implements SettingsRepository {
  final Map<String, String> data = {};

  @override
  Future<Map<String, String>> getAll() async => Map.of(data);

  @override
  Future<void> set(String key, String value) async => data[key] = value;

  @override
  Future<void> remove(String key) async => data.remove(key);

  @override
  Future<void> deleteAll() async => data.clear();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

/// Sahte internet: burç servisi ve çeviri servisi. İstekleri sayar.
class FakeNet {
  int horoscopeCalls = 0;
  int translateCalls = 0;
  bool offline = false;
  bool translateFails = false;
  String english = 'You will have a great day. Trust yourself.';

  late final client = MockClient((req) async {
    if (offline) throw http.ClientException('offline');
    if (req.url.host == 'freehoroscopeapi.com') {
      horoscopeCalls++;
      return _json({
        'data': {'horoscope': english, 'sign': req.url.queryParameters['sign']},
      });
    }
    if (req.url.host == 'api.mymemory.translated.net') {
      translateCalls++;
      if (translateFails) return _json({'responseStatus': 429, 'quotaFinished': true, 'responseData': null});
      return _json({
        'responseStatus': 200,
        'responseData': {'translatedText': 'TR(${req.url.queryParameters['q']})'},
      });
    }
    return http.Response('not found', 404);
  });
}

void main() {
  group('splitForTranslation', () {
    test('kısa metin tek parça', () {
      expect(splitForTranslation('Hello there. Bye.'), ['Hello there. Bye.']);
    });

    test('cümle sınırından böler, sınırı aşmaz', () {
      final text = List.generate(30, (i) => 'Sentence number $i is here.').join(' ');
      final parts = splitForTranslation(text, maxLength: 100);
      expect(parts.length, greaterThan(1));
      for (final p in parts) {
        expect(p.length, lessThanOrEqualTo(100));
        expect(p.endsWith('.'), isTrue);
      }
      expect(parts.join(' '), text);
    });

    test('çok uzun tek cümle kelime sınırından bölünür', () {
      final text = List.filled(60, 'word').join(' ');
      final parts = splitForTranslation(text, maxLength: 50);
      for (final p in parts) {
        expect(p.length, lessThanOrEqualTo(50));
      }
      expect(parts.join(' '), text);
    });
  });

  group('horoscopePeriodKey', () {
    final wed = DateTime(2026, 12, 2, 23, 59); // Çarşamba
    test('günlük', () => expect(horoscopePeriodKey(HoroscopePeriod.daily, wed), '2026-12-02'));
    test('haftalık = pazartesi', () => expect(horoscopePeriodKey(HoroscopePeriod.weekly, wed), '2026-11-30'));
    test('pazartesi kendi haftası', () {
      expect(horoscopePeriodKey(HoroscopePeriod.weekly, DateTime(2026, 11, 30)), '2026-11-30');
    });
    test('pazar önceki pazartesiye gider', () {
      expect(horoscopePeriodKey(HoroscopePeriod.weekly, DateTime(2026, 12, 6)), '2026-11-30');
    });
    test('aylık', () => expect(horoscopePeriodKey(HoroscopePeriod.monthly, wed), '2026-12'));
  });

  group('ZodiacSign', () {
    test('parse', () {
      expect(ZodiacSign.parse('leo'), ZodiacSign.leo);
      expect(ZodiacSign.parse('yok'), isNull);
      expect(ZodiacSign.parse(null), isNull);
    });
  });

  group('HoroscopeService', () {
    test('yorumu getirip çevirir', () async {
      final net = FakeNet();
      final h = await HoroscopeService(client: net.client).fetch(ZodiacSign.leo, HoroscopePeriod.daily);
      expect(h.translated, isTrue);
      expect(h.text, startsWith('TR('));
    });

    test('çeviri kotası bitince İngilizce döner', () async {
      final net = FakeNet()..translateFails = true;
      final h = await HoroscopeService(client: net.client).fetch(ZodiacSign.leo, HoroscopePeriod.daily);
      expect(h.translated, isFalse);
      expect(h.text, net.english);
    });

    test('internet yoksa hata fırlatır', () async {
      final net = FakeNet()..offline = true;
      expect(
        HoroscopeService(client: net.client).fetch(ZodiacSign.leo, HoroscopePeriod.daily),
        throwsA(isA<HoroscopeException>()),
      );
    });
  });

  group('HoroscopeStore', () {
    late FakeNet net;
    late FakeSettings settings;
    var now = DateTime(2026, 12, 1, 10);

    HoroscopeStore makeStore() => HoroscopeStore(
      service: HoroscopeService(client: net.client),
      settingsRepo: settings,
      clock: () => now,
    );

    setUp(() {
      net = FakeNet();
      settings = FakeSettings();
      now = DateTime(2026, 12, 1, 10);
    });

    test('burç seçilince günlük yorum gelir ve kaydedilir', () async {
      final store = makeStore();
      await store.bindUser(1);
      expect(store.sign, isNull);
      await store.setSign(ZodiacSign.aries);
      expect(settings.data['zodiac.1'], 'aries');
      final slot = store.slot(HoroscopePeriod.daily);
      expect(slot.status, HoroscopeStatus.ready);
      expect(slot.horoscope!.translated, isTrue);
      expect(settings.data.containsKey('horoscope.aries.daily'), isTrue);
    });

    test('aynı gün içinde tekrar istek atılmaz (önbellek)', () async {
      settings.data['zodiac.1'] = 'aries';
      final a = makeStore();
      await a.bindUser(1);
      expect(net.horoscopeCalls, 1);

      // Uygulama yeniden açılmış gibi: yeni store, aynı ayarlar
      final b = makeStore();
      await b.bindUser(1);
      expect(b.slot(HoroscopePeriod.daily).status, HoroscopeStatus.ready);
      expect(net.horoscopeCalls, 1);

      // Ertesi gün yeniden indirilir
      now = DateTime(2026, 12, 2, 8);
      await b.ensure(HoroscopePeriod.daily);
      expect(net.horoscopeCalls, 2);
    });

    test('internet yoksa hata, tekrar dene ile düzelir', () async {
      settings.data['zodiac.1'] = 'leo';
      net.offline = true;
      final store = makeStore();
      await store.bindUser(1);
      expect(store.slot(HoroscopePeriod.daily).status, HoroscopeStatus.error);

      net.offline = false;
      await store.ensure(HoroscopePeriod.daily); // retry olmadan tekrar denenmez
      expect(store.slot(HoroscopePeriod.daily).status, HoroscopeStatus.error);
      await store.ensure(HoroscopePeriod.daily, retry: true);
      expect(store.slot(HoroscopePeriod.daily).status, HoroscopeStatus.ready);
    });

    test('çevrilmemiş önbellek varken internet yoksa İngilizce gösterilir', () async {
      settings.data['zodiac.1'] = 'leo';
      net.translateFails = true;
      final a = makeStore();
      await a.bindUser(1);
      expect(a.slot(HoroscopePeriod.daily).horoscope!.translated, isFalse);

      net.offline = true;
      final b = makeStore();
      await b.bindUser(1);
      final slot = b.slot(HoroscopePeriod.daily);
      expect(slot.status, HoroscopeStatus.ready);
      expect(slot.horoscope!.text, net.english);
    });

    test('çıkış yapınca burç temizlenir, başka hesap kendi burcunu görür', () async {
      settings.data['zodiac.1'] = 'leo';
      settings.data['zodiac.2'] = 'pisces';
      final store = makeStore();
      await store.bindUser(1);
      expect(store.sign, ZodiacSign.leo);

      var notified = false;
      store.addListener(() => notified = true);
      final f = store.bindUser(null);
      expect(notified, isFalse, reason: 'bindUser dinleyicileri aynı anda uyarmamalı');
      await f;
      expect(notified, isTrue);
      expect(store.sign, isNull);

      await store.bindUser(2);
      expect(store.sign, ZodiacSign.pisces);
    });

    test('burç kaldırılınca ayar silinir', () async {
      final store = makeStore();
      await store.bindUser(1);
      await store.setSign(ZodiacSign.virgo);
      await store.setSign(null);
      expect(settings.data.containsKey('zodiac.1'), isFalse);
      expect(store.sign, isNull);
    });
  });
}
