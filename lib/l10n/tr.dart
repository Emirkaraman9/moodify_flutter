// Uygulamadaki TÜM kullanıcıya görünen metinler burada.
// Neden tek dosya? Metni değiştirmek için kodu aramak gerekmez; ileride başka dil eklemek de kolaylaşır.
// Sayı içeren metinler küçük fonksiyonlardır: Tr.journal.count(6) → "6 kayıt".
//
// Dil kuralı: Moodify teşhis koymaz, yorum yapmaz. Metinler yargısız ve nötr kalmalı.

// ignore_for_file: library_private_types_in_public_api

class Tr {
  static const appName = 'moodify';

  static const tabs = _Tabs();
  static const home = _Home();
  static const entry = _Entry();
  static const detail = _Detail();
  static const journal = _Journal();
  static const stats = _Stats();
  static const profile = _Profile();
  static const about = _About();
  static const onboarding = _Onboarding();
  static const auth = _Auth();
  static const forgot = _Forgot();
  static const insights = _Insights();
  static const horoscope = _Horoscope();
  static const time = _Time();
  static const lock = _Lock();
  static const notification = _Notification();
  static const common = _Common();

  /// 1 = Zor … 5 = Harika (Figma'daki etiketler)
  static const moods = {1: 'Zor', 2: 'Düşük', 3: 'Dengeli', 4: 'İyi', 5: 'Harika'};

  static String mood(int m) => moods[m] ?? '';

  /// Haftanın günleri, Pazartesi'den başlar
  static const weekdaysShort = ['P', 'S', 'Ç', 'P', 'C', 'C', 'P'];
  static const weekdaysMid = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const weekdaysLong = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
  static const months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  static const monthsShort = ['O', 'Ş', 'M', 'N', 'M', 'H', 'T', 'A', 'E', 'E', 'K', 'A'];
}

/// Türkçe'ye uygun büyük harf (i → İ, ı → I). Dart'ın `toUpperCase()`'i "i"yi "I" yapar.
String upperTr(String s) => s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// Türkçe'ye uygun küçük harf (İ → i, I → ı).
String lowerTr(String s) => s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

/// 2000 → "2.000" (Türkçe binlik ayırıcı)
String formatThousands(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

class _Tabs {
  const _Tabs();
  final home = 'Ana Sayfa';
  final journal = 'Günlüğüm';
  final stats = 'İstatistikler';
  final profile = 'Profil';
}

class _Home {
  const _Home();
  final greeting = 'Merhaba';
  final subtitle = 'Kendine küçük bir mola.';
  final heroOverline = 'BUGÜNÜN NASIL GEÇİYOR?';
  final heroTitle = 'Her duyguya\nburada yer var.';
  final heroSubtitle = 'Bir an dur. Kendini dinle.';
  final heroDoneOverline = 'BUGÜNKÜ KAYDIN';
  String heroDoneTitle(String mood) => 'Bugün kendini\n“$mood” hissettin.';
  final heroDoneSubtitle = 'İstersen kaydını güncelleyebilirsin.';
  final quickPickHint = 'Hızlıca seç';
  final heroCta = 'Ruh halimi kaydet';
  final heroEditCta = 'Kaydımı düzenle';
  final weekTitle = 'Bu haftaki yolculuğun';
  final seeAll = 'Tümü';
  String streak(int n) => n == 0 ? 'Bugün yeni bir başlangıç olabilir.' : '$n gündür üst üste kayıt';
  final writeTitle = 'Kelimelere dökmek iyi gelir.';
  final writeSubtitle = 'Bugünden aklında kalan küçük bir an var mı?';
  final writeCta = 'Günlüğüme yaz';
  final recentTitle = 'Son kayıtların';
  final recentEmptyTitle = 'Henüz kayıt yok';
  final recentEmptyBody = 'İlk kaydını oluşturduğunda burada görünecek.';
  final notifications = 'Hatırlatıcı ayarları';
  String dayEmpty(String day) => '$day, kayıt yok. Eklemek için dokun.';
  String dayFilled(String day, String mood) => '$day, $mood. Ayrıntı için dokun.';
}

class _Entry {
  const _Entry();
  final overlineNew = 'YENİ KAYIT';
  final overlineEdit = 'KAYDI DÜZENLE';
  final title = 'Ruh halini kaydet';
  final editTitle = 'Kaydını düzenle';
  final dateLabel = 'Tarih';
  final prevDay = 'Önceki gün';
  final nextDay = 'Sonraki gün';
  final existingNotice = 'Bu güne ait kaydın var; değişiklikler onun üzerine kaydedilecek.';
  final moodQuestion = 'Şu an nasıl hissediyorsun?';
  final moodHint = 'Duygunu seç. Doğru ya da yanlış cevap yok.';
  final tagsQuestion = 'Bugün seni neler etkiledi?';
  final tagsHint = 'Birden fazla seçebilirsin.';
  final noteQuestion = 'Biraz anlatmak ister misin?';
  final optional = 'İsteğe bağlı';
  final titlePlaceholder = 'Bir başlık ver (isteğe bağlı)';
  final notePlaceholder = 'Bugünden aklında kalanlar…';
  final noteLabel = 'Günlük notu';
  final titleLabel = 'Başlık';
  String counter(int n, int max) => '${formatThousands(n)} / ${formatThousands(max)}';
  final privacy = 'Bu kayıt yalnızca sana özel.';
  final save = 'Kaydımı kaydet';
  final saveDisabledHint = 'Kaydetmek için önce bir ruh hali seç.';
  final footer = 'Küçük bir kayıt, kendine büyük bir adım.';
  final saveError = 'Kayıt kaydedilemedi. Lütfen tekrar dene.';
  final back = 'Geri';
  final close = 'Kapat';
  final discardTitle = 'Değişiklikler kaydedilmedi';
  final discardBody = 'Çıkarsan bu ekrandaki değişiklikler kaybolacak.';
  final discardConfirm = 'Çık';
  final keepEditing = 'Düzenlemeye devam et';
}

class _Detail {
  const _Detail();
  final notFoundTitle = 'Kayıt bulunamadı';
  final notFoundBody = 'Bu kayıt silinmiş olabilir.';
  final noNote = 'Bu güne not eklenmemiş.';
  final tags = 'Etiketler';
  final noTags = 'Etiket seçilmemiş.';
  final edit = 'Düzenle';
  final delete = 'Sil';
  final deleteTitle = 'Kayıt silinsin mi?';
  final deleteBody = 'Bu işlem geri alınamaz.';
  final cancel = 'Vazgeç';
  final deleted = 'Kayıt silindi.';
  String updatedAt(String s) => 'Son düzenleme: $s';
}

class _Journal {
  const _Journal();
  final title = 'Günlüğüm';
  final subtitle = 'Her gün, kendine biraz daha yakın.';
  final newEntry = 'Yeni günlük yaz';
  final filterAll = 'Tüm kayıtlar';
  final filterMoods = 'Ruh halleri';
  final filterNotes = 'Günlükler';
  final search = 'Anılarında ara';
  final clearSearch = 'Aramayı temizle';
  final showCalendar = 'Takvim görünümü';
  final showList = 'Liste görünümü';
  String count(int n) => '$n kayıt';
  final emptyTitle = 'Günlüğün seni bekliyor';
  final emptyBody = 'İlk kaydını oluşturduğunda burada listelenecek.';
  final emptyCta = 'İlk kaydımı oluştur';
  final noResultsTitle = 'Sonuç bulunamadı';
  final noResultsBody = 'Farklı bir kelime ya da filtre dene.';
  final prevMonth = 'Önceki ay';
  final nextMonth = 'Sonraki ay';
  final calendarHint = 'Bir güne dokunarak kaydını aç ya da yeni kayıt ekle.';
  String monthSummary(int n) => n == 0 ? 'Bu ay kayıt yok' : 'Bu ay $n gün kayıt';
}

class _Stats {
  const _Stats();
  final title = 'İstatistikler';
  final subtitle = 'Duygularının zaman içindeki izi.';
  final week = 'Hafta';
  final month = 'Ay';
  final year = 'Yıl';
  final prev = 'Önceki dönem';
  final next = 'Sonraki dönem';
  final averageWeek = 'Haftalık ortalama';
  final averageMonth = 'Aylık ortalama';
  final averageYear = 'Yıllık ortalama';
  final outOf = '/ 5';
  final loggedDays = 'kaydedilen gün';
  final trendTitle = 'Ruh halinin ritmi';
  final trendLegend = '1 Zor  ·  3 Dengeli  ·  5 Harika';
  final weekdayTitle = 'Haftanın günlerine göre';
  final weekdayHint = 'Her günün ortalama ruh hali';
  final distributionTitle = 'Duygu dağılımı';
  final distributionTotal = 'gün';
  final tagImpactTitle = 'Etiket etkisi';
  final tagImpactHint =
      'Etiketin olduğu günlerin ortalaması, dönem ortalamasından ne kadar farklı? Bu bir eşleşmedir, neden-sonuç değildir.';
  final tagImpactEmpty = 'Etiket karşılaştırması için en az 2 gün aynı etiketi seçmiş olmalısın.';
  String tagDays(int n) => '$n gün';
  String pixelsTitle(int year) => '$year piksellerin';
  final pixelsHint = 'Her kare bir gün; renk o günün ruh hali.';
  final wordsTitle = 'En sık bahsettiğin konular';
  final wordsHint = 'Notların yalnızca bu cihazda analiz edilir.';
  final wordsEmpty = 'Notlarında tekrar eden kelimeler burada görünecek.';
  final emptyTitle = 'Bu dönemde kayıt yok';
  final emptyBody = 'Kayıt ekledikçe grafiklerin burada şekillenecek.';
  String highlightTitle(String day) => '$day günleri öne çıkıyor.';
  String highlightBody(String day, String avg) => '$day ortalaman $avg / 5.';
  final summaryTitle = 'Haftalık özet';
  final summaryBadge = 'Deneme';
  String chartA11y(String label, String avg) => '$label dönemi ruh hali grafiği. Ortalama $avg.';
}

class _Profile {
  const _Profile();
  final title = 'Profil';
  final subtitle = 'Burası tamamen sana ait.';
  final personalOverline = 'KİŞİSEL ALANIN';
  final namePlaceholder = 'İsmin';
  final editName = 'İsmi düzenle';
  final saveName = 'İsmi kaydet';
  String memberSummary(int entries) => entries == 0 ? 'Henüz kayıt yok' : '$entries kayıt';
  final accountTitle = 'Hesap';
  final logout = 'Çıkış yap';
  final logoutTitle = 'Çıkış yapılsın mı?';
  final logoutBody = 'Kayıtların silinmez. Tekrar giriş yaptığında hepsi yerinde olur.';
  final deleteAccount = 'Hesabımı sil';
  final deleteAccountHint = 'Hesabın ve tüm kayıtların kalıcı olarak silinir.';
  final deleteAccountTitle = 'Hesabın silinsin mi?';
  final deleteAccountBody = 'Hesabın ve bütün kayıtların bu cihazdan kalıcı olarak silinecek. Bu işlem geri alınamaz.';
  final deleteAccountConfirm = 'Hesabı sil';
  final preferences = 'Tercihlerin';
  final reminder = 'Günlük hatırlatıcı';
  final reminderOff = 'Kapalı';
  String reminderAt(String time) => 'Her gün ${time.replaceAll(':', '.')}';
  final reminderTimeTitle = 'Hatırlatma saati';
  final reminderUnsupported = 'Hatırlatıcı bildirimleri yalnızca Android ve iOS telefonlarda çalışır.';
  final lock = 'Uygulama kilidi';
  final lockHint = 'Açılışta Face ID / parmak izi / cihaz şifresi';
  final lockUnavailable = 'Bu cihazda biyometrik doğrulama ya da ekran kilidi ayarlı değil.';
  final export = 'Verilerimi dışa aktar';
  final exportTitle = 'Hangi biçimde aktaralım?';
  final exportJson = 'JSON (tam yedek)';
  final exportCsv = 'CSV (tablo)';
  final exportEmpty = 'Dışa aktarılacak kayıt yok.';
  final exportError = 'Dosya oluşturulamadı.';
  String exportSaved(String path) => 'Dosya kaydedildi: $path';
  final appearance = 'Görünüm';
  final themeSystem = 'Sistem';
  final themeLight = 'Açık';
  final themeDark = 'Koyu';
  final help = 'Hakkında ve sorumluluk notu';
  final dataTitle = 'Veriler';
  final demo = 'Demo verisi yükle (60 gün)';
  final demoHint = 'Mevcut kayıtların yerine örnek kayıtlar gelir.';
  final demoConfirmTitle = 'Demo verisi yüklensin mi?';
  final demoConfirmBody = 'Mevcut tüm kayıtların silinip yerine 60 günlük örnek kayıt eklenecek.';
  final demoConfirm = 'Yükle';
  final demoDone = '60 günlük demo verisi yüklendi.';
  final deleteAll = 'Tüm kayıtlarımı sil';
  final deleteAllHint = 'Kayıtların silinir, hesabın kalır.';
  final deleteAllTitle = 'Tüm kayıtların silinsin mi?';
  final deleteAllBody = 'Bütün kayıtların kalıcı olarak silinecek, hesabın açık kalacak. Bu işlem geri alınamaz.';
  final deleteAllDone = 'Tüm kayıtların silindi.';
  final deleteAllConfirm = 'Hepsini sil';
  final cancel = 'Vazgeç';
  final ok = 'Tamam';
  final disclaimerTitle = 'Senin hikâyen, senin kontrolünde.';
  final disclaimerBody = 'Moodify kişisel günlük ve takip içindir.\nSağlık teşhisi koymaz.';
  final notificationDenied =
      'Bildirim izni verilmedi. Telefon ayarlarından Moodify için bildirimlere izin verebilirsin.';
}

class _About {
  const _About();
  final title = 'Hakkında';
  final subtitle = 'Moodify nedir, ne değildir?';
  final whatTitle = 'Moodify nedir?';
  final whatBody =
      'Moodify, her gün nasıl hissettiğini kaydedebileceğin kişisel bir günlük ve takip aracıdır. Ruh halini, seni etkileyen şeyleri ve kısa notlarını tek yerde tutar.';
  final notTitle = 'Ne değildir?';
  final notBody =
      'Moodify bir sağlık uygulaması değildir. Teşhis koymaz ve tedavi önermez. Grafikler girdiğin sayıların özetidir; "Senin için" önerileri ise kayıtlarındaki desenlere dayanan küçük günlük fikirlerdir, tıbbi tavsiye değildir.';
  final supportTitle = 'Destek almak istersen';
  final supportBody =
      'Kendini uzun süredir iyi hissetmiyorsan bir sağlık profesyoneliyle ya da güvendiğin biriyle konuşmak iyi gelebilir. Acil bir durumda 112\'yi arayabilirsin.';
  final privacyTitle = 'Gizlilik';
  final privacyBody =
      'Hesabın da kayıtların da yalnızca bu cihazda saklanır; şifren düz metin olarak değil, şifrelenmiş (hash) olarak tutulur. Sunucu yok, reklam yok. Verilerini istediğin zaman dışa aktarabilir ya da silebilirsin.';
  String version(String v) => 'Sürüm $v';
}

class OnboardingSlide {
  const OnboardingSlide(this.title, this.body);
  final String title;
  final String body;
}

class _Onboarding {
  const _Onboarding();
  final tagline = 'SANA AİT BİR ALAN';
  final slides = const [
    OnboardingSlide('Kendine kulak ver.', 'Duygularını fark et, hikâyeni kendin yaz.'),
    OnboardingSlide(
      'Yalnızca senin için.',
      'Moodify kişisel bir günlüktür. Sağlık teşhisi koymaz, yorum yapmaz. Kayıtların sadece bu cihazda kalır.',
    ),
    OnboardingSlide('Her gün hatırlatalım mı?', "Saatini sen seç. İstediğin zaman Profil'den değiştirebilirsin."),
  ];
  final reminderLabel = 'Her gün hatırlat';
  final next = 'Devam et';
  final start = 'Başlayalım';
  final skip = 'Atla';
  String page(int i, int n) => 'Sayfa $i / $n';
}

class _Auth {
  const _Auth();
  final loginTitle = 'Tekrar hoş geldin.';
  final loginBody = 'Günlüğüne devam etmek için giriş yap.';
  final registerTitle = 'Hesabını oluştur.';
  final registerBody = 'Kayıtların bu hesaba bağlı ve yalnızca bu cihazda saklanır.';
  final loginTab = 'Giriş yap';
  final registerTab = 'Üye ol';
  final name = 'İsmin';
  final email = 'E-posta';
  final password = 'Şifre';
  String passwordNew(int min) => 'Şifre (en az $min karakter)';
  final passwordAgain = 'Şifre (tekrar)';
  final showPassword = 'Şifreyi göster';
  final hidePassword = 'Şifreyi gizle';
  final show = 'Göster';
  final hide = 'Gizle';
  final loginCta = 'Giriş yap';
  final registerCta = 'Hesabımı oluştur';
  final toRegister = 'Hesabın yok mu? Üye ol';
  final toLogin = 'Zaten hesabın var mı? Giriş yap';
  final errorName = 'İsmini yazmalısın.';
  final errorEmail = 'Geçerli bir e-posta adresi yaz.';
  String errorPasswordShort(int min) => 'Şifre en az $min karakter olmalı.';
  final errorPasswordSpecial = 'Şifre en az bir özel karakter içermeli (ör. ! ? . * - _ @ #).';
  String passwordRule(int min) => 'En az $min karakter ve en az bir özel karakter (ör. ! ? . * - _ @ #)';
  final forgotLink = 'Şifremi unuttum';
  final errorPasswordMismatch = 'Şifreler birbiriyle aynı değil.';
  final errorPasswordEmpty = 'Şifreni yazmalısın.';
  final errorEmailTaken = 'Bu e-posta ile zaten bir hesap var. Giriş yapmayı dene.';
  final errorWrong = 'E-posta ya da şifre hatalı.';
  final errorUnknown = 'Bir sorun oluştu. Lütfen tekrar dene.';
  final or = 'veya';
  final googleCta = 'Google ile devam et';
  final googleNotConfigured = 'Google ile giriş henüz ayarlanmadı. Şimdilik e-posta ve şifreyle devam edebilirsin.';
  final googleUnsupported = 'Bu cihazda Google ile giriş desteklenmiyor.';
  String googleConfigError(String detail) => 'Google ile giriş ayarlarında bir sorun var. ($detail)';
  String googleFailed(String detail) => 'Google ile giriş yapılamadı. ($detail)';
}

class _Forgot {
  const _Forgot();
  final title = 'Şifreni mi unuttun?';
  final body = 'Hesabının e-posta adresini yaz, sana 6 haneli bir kod gönderelim.';
  final sendCta = 'Kod gönder';
  final codeTitle = 'Kodu gir';
  String codeBody(String email, int minutes) =>
      '$email adresine 6 haneli bir kod gönderdik. Kod $minutes dakika geçerli. Gelen kutunda yoksa spam klasörüne de bak.';
  final code = '6 haneli kod';
  final newPassword = 'Yeni şifre';
  final newPasswordAgain = 'Yeni şifre (tekrar)';
  final resetCta = 'Şifremi değiştir';
  final resend = 'Kodu tekrar gönder';
  String resendIn(int s) => 'Kodu tekrar gönder ($s sn)';
  final resent = 'Yeni kod gönderildi.';
  final changeEmail = 'E-postayı değiştir';
  final done = 'Şifren değişti, giriş yapıldı.';
  final errorNoAccount = 'Bu e-postayla bu cihazda bir hesap yok.';
  String errorWait(int s) => 'Yeni kod istemek için $s saniye bekle.';
  final errorCodeFormat = 'Kod 6 rakamdan oluşmalı.';
  final errorCodeInvalid = 'Kodun süresi dolmuş ya da geçersiz. Yeni kod iste.';
  String errorCodeWrong(int left) => 'Kod hatalı. $left deneme hakkın kaldı.';
  final errorTooMany = 'Çok fazla hatalı deneme. Yeni kod iste.';
  final errorNotConfigured = 'E-posta gönderimi henüz ayarlanmadı, şu an kod gönderilemiyor.';
  final errorOffline = 'Kod gönderilemedi. İnternet bağlantını kontrol edip tekrar dene.';
  String errorSend(int status, String reason) =>
      'Kod gönderilemedi (hata $status). Biraz sonra tekrar dene.${reason.isEmpty ? '' : '\nEmailJS: $reason'}';
}

class _Insights {
  const _Insights();
  final title = 'Senin için';
  final subtitle = 'Son 30 günündeki kayıtlara göre küçük fikirler.';
  final homeTitle = 'Senin için';
  final seeAll = 'Tümü';
  final supportBadge = 'Destek';
  final footer =
      'Bu öneriler kayıtlarındaki desenlere bakan basit kurallarla, tamamen bu cihazda üretilir. Bir eşleşme neden-sonuç anlamına gelmez; öneriler tıbbi tavsiye değildir.';

  String startTitle(int n, int min) => 'Önerilerin hazırlanıyor ($n / $min gün)';
  final startBody =
      'En az 5 gün kayıt tuttuğunda burada sana iyi gelen ve zorlayan şeyleri göstermeye başlayacağız. Etiket seçmek önerileri daha isabetli yapar.';

  final supportTitle = 'Son günler zor geçiyor gibi.';
  final supportBody =
      "Kendine nazik olmayı unutma. Güvendiğin biriyle konuşmak, kısa bir yürüyüş ya da dinlenmek iyi gelebilir. Bu his uzun sürerse bir uzmana danışmak destek olabilir. Acil bir durumda 112'yi arayabilirsin.";

  String drainTitle(String tag, String diff) => '“$tag” olan günlerde ortalaman $diff puan daha düşük.';
  String boostTitle(String tag, String diff) => '“$tag” olan günlerde ortalaman $diff puan daha yüksek.';

  /// Varsayılan etiketlere özel öneriler; kullanıcının eklediği etiketler için genel cümle.
  String drainTip(String tag) =>
      _drainTips[tag] ??
      '“$tag” olan günlerde kendine küçük bir mola ya da keyif verecek bir şey ayırmayı deneyebilirsin.';
  String boostTip(String tag) =>
      _boostTips[tag] ?? '“$tag” sana iyi geliyor gibi. Bu hafta ona biraz daha yer açmayı deneyebilirsin.';

  static const _drainTips = {
    'Uyku kötü': 'Yatmadan önce ekranı biraz erken bırakmak ya da her gün aynı saatte yatmak uykuna iyi gelebilir.',
    'Ekran süresi fazla':
        'Telefonun ekran süresi sınırını kullanmayı ya da gün içinde kısa "ekransız" molalar vermeyi deneyebilirsin.',
    'Okul/İş': 'Yoğun günlerde arada 5 dakikalık molalar ve işi küçük parçalara bölmek yükü hafifletebilir.',
    'Aile': 'Aileyle geçen yoğun günlerde kendine kısa, sakin bir an ayırmak iyi gelebilir.',
    'Kahve': 'Kahveyi öğleden sonra azaltmak ya da yanına su içmek gün içindeki dalgalanmaya iyi gelebilir.',
  };
  static const _boostTips = {
    'Spor': 'Bu hafta kısa bir yürüyüş ya da 10 dakikalık bir egzersiz bile iyi gelebilir.',
    'Uyku iyi': 'İyi uyuduğun gecelerdeki düzenini (yatış saati, ekran, ortam) korumayı deneyebilirsin.',
    'Arkadaşlar': 'Sevdiğin biriyle kısa bir buluşma ya da telefon konuşması planlayabilirsin.',
    'Aile': 'Ailenle birlikte geçireceğin küçük bir an (bir yemek, bir sohbet) planlayabilirsin.',
    'Dışarı çıktım': 'Gün içinde birkaç dakika açık havaya çıkmak iyi gelebilir.',
    'Kahve': 'Sevdiğin bir kahve molasını kendine küçük bir ödül olarak planlayabilirsin.',
    'Okul/İş': 'Üretken hissettiğin günlerin düzenini fark etmek, diğer günlere de taşımana yardımcı olabilir.',
  };

  String rhythmTitle(String day, String avg, String overall) =>
      '$day günleri biraz daha zor geçiyor: ortalaman $avg, genel ortalaman $overall.';
  String rhythmBody(String day) =>
      '$day gününe küçük, keyifli bir plan eklemeyi ya da o günün yükünü hafifletmeyi deneyebilirsin.';

  String trendUpTitle(String diff) => 'Bu hafta geçen haftadan $diff puan daha iyi.';
  final trendUpBody = 'Bu hafta neler farklıydı? Kısa bir not almak, iyi gelenleri hatırlamana yardımcı olabilir.';
  String trendDownTitle(String diff) => 'Bu hafta geçen haftaya göre $diff puan daha düşük.';
  final trendDownBody =
      'Bu hafta seni neyin zorladığını bir iki cümleyle yazmak ve kendine küçük bir dinlenme anı ayırmak iyi gelebilir.';

  String streakTitle(int n) => '$n gündür kesintisiz kayıt tutuyorsun.';
  final streakBody = 'Kendini dinlemeye zaman ayırman güzel bir alışkanlık. Böyle devam!';
  String sparseTitle(int n) => 'Son 14 günde $n gün kayıt var.';
  final sparseBody = 'Daha sık kayıt tuttukça öneriler de daha isabetli olur.';
  final sparseBodyReminder =
      "Daha sık kayıt tuttukça öneriler de daha isabetli olur. Profil'den günlük hatırlatıcıyı açabilirsin.";

  final quietTitle = 'Şimdilik belirgin bir desen yok.';
  final quietBody = 'Ruh halin dengeli görünüyor. Etiket seçmeye devam ettikçe neyin iyi geldiğini birlikte göreceğiz.';
}

class _Time {
  const _Time();
  final hour = 'Saat';
  final minute = 'Dakika';
  String increase(String unit) => '$unit artır';
  String decrease(String unit) => '$unit azalt';
}

class _Lock {
  const _Lock();
  final title = 'Moodify kilitli';
  final body = 'Devam etmek için kimliğini doğrula.';
  final unlock = 'Kilidi aç';
  final prompt = 'Moodify kilidini aç';
}

class _Notification {
  const _Notification();
  final title = 'Bugün nasılsın?';
  final body = 'Birkaç saniyeni ayırıp günü kaydetmek ister misin?';
  final channel = 'Günlük hatırlatıcı';
}

class _Horoscope {
  const _Horoscope();
  final homeTitle = 'Burcun';
  final screenTitle = 'Burç yorumu';
  final more = 'Devamı';
  final pickTitle = 'Burcunu seç';
  final pickBody = 'Burcunu seçersen her gün yorumun burada görünür.';
  final pickCta = 'Burç seç';
  final profileRow = 'Burcum';
  final notSelected = 'Seçilmedi';
  final hide = 'Burç yorumu gösterme';
  final change = 'Burcu değiştir';
  final daily = 'Günlük';
  final weekly = 'Haftalık';
  final monthly = 'Aylık';
  final today = 'BUGÜN';
  final thisWeek = 'BU HAFTA';
  final thisMonth = 'BU AY';
  final loading = 'Yorum getiriliyor…';
  final errorTitle = 'Yorum şu an alınamadı';
  final errorBody = 'İnternet bağlantını kontrol edip tekrar deneyebilirsin.';
  final notTranslated = 'Çeviri şu an yapılamadı, yorum İngilizce gösteriliyor.';
  final footer =
      'Burç yorumları eğlence amaçlıdır. freehoroscopeapi.com sitesinden alınır ve MyMemory ile otomatik olarak Türkçeye çevrilir; bu yüzden bazı cümleler biraz çeviri gibi görünebilir. Bu servislere sadece burcun gönderilir, kayıtların ve hesap bilgilerin gönderilmez.';
}

class _Common {
  const _Common();
  final loading = 'Yükleniyor…';
  final errorTitle = 'Bir şeyler ters gitti';
  final retry = 'Tekrar dene';
}
