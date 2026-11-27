import '../data/models.dart';
import '../utils/dates.dart';

/// Demo veri üretici: sunum ve test için son N günü gerçekçi kayıtlarla doldurur.
/// Tamamen rastgele değil: hafta sonu ve bazı etiketler ruh halini hafifçe yukarı/aşağı çeker,
/// böylece istatistik ekranındaki grafikler anlamlı desenler gösterir.
/// Sabit "seed" kullanılır → her yüklemede aynı veri (sunumda sürpriz olmaz).

/// Etiket adına göre ruh hali etkisi (yalnızca demo modeli)
const _tagEffect = {
  'Uyku iyi': 0.5,
  'Uyku kötü': -0.8,
  'Spor': 0.6,
  'Okul/İş': -0.2,
  'Arkadaşlar': 0.45,
  'Aile': 0.3,
  'Kahve': 0.1,
  'Dışarı çıktım': 0.4,
  'Ekran süresi fazla': -0.45,
};

/// Etiket seçilme olasılıkları
const _tagChance = {
  'Uyku iyi': 0.4,
  'Uyku kötü': 0.2,
  'Spor': 0.3,
  'Okul/İş': 0.6,
  'Arkadaşlar': 0.3,
  'Aile': 0.25,
  'Kahve': 0.55,
  'Dışarı çıktım': 0.35,
  'Ekran süresi fazla': 0.25,
};

const _titles = {
  1: ['Ağır bir gün', 'Biraz yorgunum', 'Zor geçen saatler'],
  2: ['Durgun bir gün', 'Pek enerjim yoktu', 'Yavaş ilerleyen gün'],
  3: ['Sıradan bir gün', 'Dengeli bir gün', 'Ne iyi ne kötü'],
  4: ['Küçük şeyler, güzel hisler', 'Keyifli bir akşam', 'Güzel bir yürüyüş'],
  5: ['Sevdiklerimle bir pazar', 'Kendime ayırdığım gün', 'Harika bir gün'],
};

const _noteByTag = {
  'Uyku iyi': ['Gece deliksiz uyudum, sabah dinç uyandım.', 'Erken yattım, güne enerjik başladım.'],
  'Uyku kötü': ['Gece pek uyuyamadım, gün boyu biraz yorgundum.', 'Geç saate kadar uyanıktım.'],
  'Spor': ['Akşam koşuya çıktım, kafam hafifledi.', 'Spor salonunda güzel bir antrenman yaptım.'],
  'Okul/İş': ['Yoğun bir gündü, bir sunumu yetiştirdim.', 'Proje üzerinde uzun uzun çalıştım.'],
  'Arkadaşlar': ['Bir arkadaşımla uzun uzun sohbet ettik.', 'Arkadaşlarla akşam yemeğine çıktık.'],
  'Aile': ['Ailemle uzun bir kahvaltı yaptık.', 'Annemle telefonda konuştum.'],
  'Kahve': ['Sabah kahvemi acele etmeden içtim.', 'Yeni bir kafede kahve denedim.'],
  'Dışarı çıktım': ['Parkta yürüyüş yaptım, hava çok güzeldi.', 'Sahilde biraz vakit geçirdim.'],
  'Ekran süresi fazla': ['Telefonda fazla zaman geçirdim.', 'Akşam dizi izlerken saat ilerledi.'],
};

const _genericNotes = [
  'Kitabımdan birkaç bölüm okudum.',
  'Bugün kendime biraz zaman ayırdım.',
  'Akşam yemeğini kendim hazırladım.',
  'Müzik dinleyip biraz dinlendim.',
];

/// Küçük, tekrarlanabilir rastgele sayı üretici (mulberry32).
/// Dart'ın `Random(seed)`'i de olurdu; bunu seçtik çünkü Expo sürümüyle AYNI demo veriyi üretir.
/// JS'deki 32-bit tamsayı işlemlerini Dart'ta `toSigned(32)` / `& 0xFFFFFFFF` ile taklit ediyoruz.
double Function() _seeded(int seed) {
  var a = seed;
  int imul(int x, int y) => (x * y).toSigned(32);
  int u(int x) => x & 0xFFFFFFFF; // işaretsiz 32-bit görünüm (JS'deki >>> için)
  return () {
    a = (a + 0x6D2B79F5).toSigned(32);
    var t = imul(a ^ (u(a) >> 15), 1 | a);
    t = ((t + imul(t ^ (u(t) >> 7), 61 | t)).toSigned(32)) ^ t;
    return u(t ^ (u(t) >> 14)) / 4294967296;
  };
}

List<EntryInput> generateDemoEntries(List<Tag> tags, {int days = 60, DateTime? today}) {
  final now = today ?? DateTime.now();
  final rand = _seeded(20261117);
  T pick<T>(List<T> list) => list[(rand() * list.length).floor()];
  final result = <EntryInput>[];

  for (var i = days - 1; i >= 0; i--) {
    final d = DateTime(now.year, now.month, now.day - i);
    // Bugünü boş bırak (kullanıcı ilk kaydı kendisi yapabilsin) ve ~%10 günü atla (gerçekçilik)
    if (i == 0 || rand() < 0.1) continue;

    final weekend = weekdayIndex(d) >= 5;
    final chosen = tags.where((t) {
      if (t.name == 'Okul/İş' && weekend) return false;
      return rand() < (_tagChance[t.name] ?? 0.2);
    }).toList();
    // "Uyku iyi" ve "Uyku kötü" aynı gün olmasın
    final sleepBad = chosen.any((t) => t.name == 'Uyku kötü');
    final finalTags = chosen.where((t) => !(sleepBad && t.name == 'Uyku iyi')).toList();

    var score = 3.1 + (weekend ? 0.5 : 0) + (rand() - 0.5) * 2.6;
    for (final t in finalTags) {
      score += _tagEffect[t.name] ?? 0;
    }
    if (rand() < 0.07) score -= 1.6; // ara sıra gelen ağır günler (gerçekçi dağılım için)
    final mood = score.round().clamp(1, 5);

    final hasNote = rand() < 0.7;
    final noteParts = finalTags
        .where((t) => _noteByTag.containsKey(t.name))
        .take(2)
        .map((t) => pick(_noteByTag[t.name]!))
        .toList();
    if (noteParts.isEmpty) noteParts.add(pick(_genericNotes));

    result.add(
      EntryInput(
        date: toIsoDate(d),
        mood: mood,
        title: hasNote ? pick(_titles[mood]!) : null,
        note: hasNote ? noteParts.join(' ') : null,
        tagIds: finalTags.map((t) => t.id).toList(),
      ),
    );
  }
  return result;
}
