import 'dart:convert';

import 'package:http/http.dart' as http;

/// Burç yorumları internetten gelir (uygulamaya gömülü değil):
///  1. freehoroscopeapi.com → İngilizce günlük/haftalık/aylık yorum (anahtar gerekmez)
///  2. MyMemory çeviri servisi → Türkçeye çeviri (anahtar gerekmez, günde ~5000 karakter)
///
/// Servislere sadece burç adı ve yorum metni gider; isim, e-posta veya kayıtlar asla gönderilmez.

enum ZodiacSign {
  aries('Koç', '♈', '21 Mar – 19 Nis'),
  taurus('Boğa', '♉', '20 Nis – 20 May'),
  gemini('İkizler', '♊', '21 May – 20 Haz'),
  cancer('Yengeç', '♋', '21 Haz – 22 Tem'),
  leo('Aslan', '♌', '23 Tem – 22 Ağu'),
  virgo('Başak', '♍', '23 Ağu – 22 Eyl'),
  libra('Terazi', '♎', '23 Eyl – 22 Eki'),
  scorpio('Akrep', '♏', '23 Eki – 21 Kas'),
  sagittarius('Yay', '♐', '22 Kas – 21 Ara'),
  capricorn('Oğlak', '♑', '22 Ara – 19 Oca'),
  aquarius('Kova', '♒', '20 Oca – 18 Şub'),
  pisces('Balık', '♓', '19 Şub – 20 Mar');

  const ZodiacSign(this.label, this.symbol, this.dates);

  /// Türkçe adı ("Koç")
  final String label;

  /// Burç sembolü ("♈"); emoji gibi renkli çizilmesin diye metin olarak gösterilir
  final String symbol;
  final String dates;

  static ZodiacSign? parse(String? s) {
    for (final z in values) {
      if (z.name == s) return z;
    }
    return null;
  }
}

enum HoroscopePeriod { daily, weekly, monthly }

/// Bir yorum. `translated` false ise çeviri yapılamamış, metin İngilizcedir.
class Horoscope {
  const Horoscope({required this.text, required this.translated});

  final String text;
  final bool translated;

  Map<String, Object> toJson() => {'text': text, 'translated': translated};

  static Horoscope fromJson(Map<String, dynamic> j) =>
      Horoscope(text: j['text'] as String, translated: j['translated'] == true);
}

class HoroscopeException implements Exception {
  const HoroscopeException(this.message);
  final String message;

  @override
  String toString() => 'HoroscopeException: $message';
}

class HoroscopeService {
  HoroscopeService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _timeout = Duration(seconds: 12);

  /// İngilizce yorumu getirir, Türkçeye çevirir. Yorum alınamazsa [HoroscopeException] fırlatır;
  /// sadece çeviri başarısız olursa İngilizce metni `translated: false` ile döner.
  Future<Horoscope> fetch(ZodiacSign sign, HoroscopePeriod period) async {
    final english = await _fetchEnglish(sign, period);
    try {
      return Horoscope(text: await translate(english), translated: true);
    } catch (_) {
      return Horoscope(text: english, translated: false);
    }
  }

  Future<String> _fetchEnglish(ZodiacSign sign, HoroscopePeriod period) async {
    final uri = Uri.https('freehoroscopeapi.com', '/api/v1/get-horoscope/${period.name}', {'sign': sign.name});
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(_timeout);
    } catch (_) {
      throw const HoroscopeException('network');
    }
    if (res.statusCode != 200) throw HoroscopeException('http ${res.statusCode}');
    try {
      final data = (jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      final text = (data['horoscope'] as String).trim();
      if (text.isEmpty) throw const FormatException('empty');
      return text;
    } catch (_) {
      throw const HoroscopeException('format');
    }
  }

  /// MyMemory tek istekte en fazla 500 bayt kabul eder; metni cümle sınırlarından parçalara böler.
  Future<String> translate(String english) async {
    final parts = <String>[];
    for (final chunk in splitForTranslation(english)) {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {'q': chunk, 'langpair': 'en|tr'});
      final res = await _client.get(uri).timeout(_timeout);
      if (res.statusCode != 200) throw HoroscopeException('translate http ${res.statusCode}');
      final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      // Kota bitince servis 200 döner ama metnin yerine uyarı yazar; bunu çeviri saymayız
      final status = j['responseStatus'];
      final text = (j['responseData'] as Map<String, dynamic>?)?['translatedText'] as String?;
      if (j['quotaFinished'] == true || (status != 200 && status != '200') || text == null || text.isEmpty) {
        throw const HoroscopeException('translate quota');
      }
      if (text.toUpperCase().contains('MYMEMORY WARNING')) throw const HoroscopeException('translate quota');
      parts.add(text.trim());
    }
    return parts.join(' ');
  }

  void close() => _client.close();
}

/// Metni cümlelerden bölerek her biri [maxLength] karakteri geçmeyen parçalara ayırır.
/// Tek bir cümle bile uzunsa kelime sınırından bölünür.
List<String> splitForTranslation(String text, {int maxLength = 450}) {
  final sentences = text.trim().split(RegExp(r'(?<=[.!?])\s+'));
  final chunks = <String>[];
  var current = '';

  void push(String piece) {
    if (current.isEmpty) {
      current = piece;
    } else if (current.length + 1 + piece.length <= maxLength) {
      current = '$current $piece';
    } else {
      chunks.add(current);
      current = piece;
    }
  }

  for (final s in sentences) {
    if (s.length <= maxLength) {
      push(s);
      continue;
    }
    for (final w in s.split(' ')) {
      push(w);
    }
  }
  if (current.isNotEmpty) chunks.add(current);
  return chunks;
}

/// Önbellek anahtarı: aynı dönem içinde yorum bir kez indirilir.
/// Günlük → "2026-12-01", haftalık → haftanın pazartesi günü, aylık → "2026-12".
String horoscopePeriodKey(HoroscopePeriod p, DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  String iso(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
  return switch (p) {
    HoroscopePeriod.daily => iso(now),
    HoroscopePeriod.weekly => iso(DateTime(now.year, now.month, now.day - (now.weekday - 1))),
    HoroscopePeriod.monthly => '${now.year}-${two(now.month)}',
  };
}
