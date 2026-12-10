/// "Google ile devam et" ayarı.
///
/// Neden bir kimlik gerekiyor? Google, giriş penceresini yalnızca kendisine kayıtlı uygulamalara
/// açar. Kayıt Google Cloud Console'da yapılır (ücretsiz):
///  1. "Android" türünde bir OAuth istemcisi: paket adı `com.moodify.moodify` + imza anahtarının SHA-1'i.
///     Bunun kimliği uygulamaya yazılmaz; Google, uygulamayı paket adı + imzadan tanır.
///  2. "Web uygulaması" türünde bir OAuth istemcisi: kimliği (….apps.googleusercontent.com) aşağıya
///     yazılır. Android'deki giriş sistemi (Credential Manager) bu kimliği istiyor.
///
/// Bu kimlik gizli değildir (uygulamayı açan herkes görebilir); gizli anahtar (client secret) uygulamaya girmez.
/// Boş bırakılırsa uygulama çalışır ama Google butonu "henüz ayarlanmadı" der.
class GoogleConfig {
  const GoogleConfig._();

  /// Derlerken `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` ile de verilebilir.
  static const serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '781596561447-g1hh912o8jvtcr022mjvf23cddjf0r0p.apps.googleusercontent.com',
  );

  static bool get isConfigured => serverClientId.isNotEmpty;
}
