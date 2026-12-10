import 'package:google_sign_in/google_sign_in.dart';

import '../config/google_config.dart';
import '../l10n/tr.dart';

/// Google hesabından aldığımız bilgiler: yalnızca e-posta ve isim.
class GoogleProfile {
  const GoogleProfile({required this.email, required this.name});
  final String email;
  final String name;
}

/// Google girişi başarısız olunca fırlatılır; mesaj ekranda olduğu gibi gösterilir.
class GoogleAuthException implements Exception {
  const GoogleAuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// "Google ile devam et" (gerçekte Google, testlerde sahte).
abstract class GoogleAuth {
  /// Hesap seçme penceresini açar. Kullanıcı vazgeçerse null döner.
  Future<GoogleProfile?> signIn();

  /// Çıkışta Google oturumunu da kapatır; bir sonraki girişte hesap yeniden seçilebilsin diye.
  Future<void> signOut();
}

/// google_sign_in paketiyle gerçek giriş.
///
/// Google'dan erişim izni (Drive, Kişiler vb.) istenmez; sadece "bu kişi kim?" sorusunun cevabı
/// (e-posta + isim) alınır. Hesaplar yine telefonda, Moodify'ın sunucusu yok.
class GoogleSignInAuth implements GoogleAuth {
  bool _initialized = false;

  Future<void> _init() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize(serverClientId: GoogleConfig.serverClientId);
    _initialized = true;
  }

  @override
  Future<GoogleProfile?> signIn() async {
    if (!GoogleConfig.isConfigured) throw GoogleAuthException(Tr.auth.googleNotConfigured);
    try {
      await _init();
      if (!GoogleSignIn.instance.supportsAuthenticate()) throw GoogleAuthException(Tr.auth.googleUnsupported);
      final account = await GoogleSignIn.instance.authenticate();
      final name = (account.displayName ?? '').trim();
      return GoogleProfile(email: account.email, name: name.isEmpty ? account.email.split('@').first : name);
    } on GoogleSignInException catch (e) {
      return switch (e.code) {
        GoogleSignInExceptionCode.canceled || GoogleSignInExceptionCode.interrupted => null,
        GoogleSignInExceptionCode.clientConfigurationError || GoogleSignInExceptionCode.providerConfigurationError =>
          throw GoogleAuthException(Tr.auth.googleConfigError(e.description ?? e.code.name)),
        _ => throw GoogleAuthException(Tr.auth.googleFailed(e.description ?? e.code.name)),
      };
    }
  }

  @override
  Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google oturumu kapanamasa da Moodify'dan çıkış yapılmış olur; önemli değil.
    }
  }
}
