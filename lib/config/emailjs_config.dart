/// EmailJS ayarları: "Şifremi unuttum" kodunu e-postayla göndermek için.
///
/// Neden EmailJS? Moodify'ın sunucusu yok; hesaplar sadece telefonda. EmailJS, uygulamanın
/// doğrudan e-posta göndermesini sağlayan bir servis. Uygulamaya yalnızca **herkese açık anahtar**
/// (public key) konur; bu anahtarla sadece EmailJS panelinde hazırlanan şablon (şifre sıfırlama
/// kodu e-postası) gönderilebilir. Gizli bir şifre ya da e-posta hesabının şifresi uygulamaya girmez.
///
/// Değerler EmailJS panelinden alınır (https://dashboard.emailjs.com):
///  - serviceId  → Email Services sayfasındaki "Service ID" (ör. service_abc123)
///  - templateId → Email Templates sayfasındaki "Template ID" (ör. template_xyz789)
///  - publicKey  → Account sayfası (dashboard.emailjs.com/admin/account) → "Public Key"; telefondan gönderim için Account → Security'de API istekleri açık olmalı
///
/// Değerler herkese açık bilgilerdir (uygulamayı açan görebilir); gizli anahtar burada yok.
/// Boş bırakılırsa uygulama çalışır ama "Şifremi unuttum" kod gönderemez ve bunu ekranda söyler.
class EmailJsConfig {
  const EmailJsConfig({required this.serviceId, required this.templateId, required this.publicKey});

  final String serviceId;
  final String templateId;
  final String publicKey;

  bool get isConfigured => serviceId.isNotEmpty && templateId.isNotEmpty && publicKey.isNotEmpty;

  /// Uygulamanın kullandığı ayarlar. Derlerken `--dart-define=EMAILJS_SERVICE_ID=...` ile de verilebilir.
  static const current = EmailJsConfig(
    serviceId: String.fromEnvironment('EMAILJS_SERVICE_ID', defaultValue: 'service_zj8cs9n'),
    templateId: String.fromEnvironment('EMAILJS_TEMPLATE_ID', defaultValue: 'template_t4gk75f'),
    publicKey: String.fromEnvironment('EMAILJS_PUBLIC_KEY', defaultValue: '783-QAwUfRrUEVONH'),
  );
}
