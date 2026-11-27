import 'package:flutter/foundation.dart';

import '../services/lock_service.dart';

/// Kilit durumu. Kilit açıksa uygulama açılışta ve arka plandan dönüşte kilitlenir;
/// kullanıcı doğrulama yapana kadar içerik gizlenir.
class LockStore extends ChangeNotifier {
  bool locked = false;
  bool authenticating = false;

  void lock() {
    if (locked) return;
    locked = true;
    notifyListeners();
  }

  Future<void> unlock() async {
    if (authenticating) return; // aynı anda iki doğrulama penceresi açılmasın
    authenticating = true;
    notifyListeners();
    try {
      final ok = await LockService.authenticate();
      locked = !ok;
    } finally {
      authenticating = false;
      notifyListeners();
    }
  }
}
