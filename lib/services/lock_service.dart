import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import '../l10n/tr.dart';

/// Uygulama kilidi: Face ID / parmak izi, yoksa cihazın kendi ekran şifresi
/// (Windows'ta Windows Hello). Biz şifre saklamayız; doğrulamayı tamamen işletim sistemi yapar.
class LockService {
  LockService._();

  static final _auth = LocalAuthentication();

  /// Cihazda en az bir kilit yöntemi (biyometri ya da ekran şifresi) ayarlı mı?
  static Future<bool> canUseLock() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcıdan kimlik doğrulaması ister. Başarılıysa true.
  static Future<bool> authenticate() async {
    if (kIsWeb) return true;
    try {
      return await _auth.authenticate(
        localizedReason: Tr.lock.prompt,
        // false: biyometri olmazsa cihaz şifresine/desenine düşebilsin
        biometricOnly: false,
        // Doğrulama penceresi açıkken uygulama arka plana giderse dönüşte tekrar sorsun
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      // Kullanıcı vazgeçti, çok fazla deneme yaptı ya da cihazda kilit yok
      return false;
    } catch (_) {
      return false;
    }
  }
}
