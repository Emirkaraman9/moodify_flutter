import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../data/entries_repository.dart';
import '../data/models.dart';
import '../l10n/tr.dart';
import 'entries_store.dart';

/// Oturum: kim giriş yaptı?
///
/// Giriş yapan kullanıcının id'si `settings` tablosunda (`sessionUserId`) tutulur; uygulama
/// kapanıp açılınca tekrar şifre sormadan aynı hesapla devam edilir. Çıkış yapınca silinir.
/// Kullanıcı değişince kayıt listesi de o kullanıcınınkiyle yeniden yüklenir.
class AuthStore extends ChangeNotifier {
  AuthStore(
    this._entries, {
    AuthRepository authRepo = const AuthRepository(),
    SettingsRepository settingsRepo = const SettingsRepository(),
  }) : _repo = authRepo,
       _settings = settingsRepo;

  final EntriesStore _entries;
  final AuthRepository _repo;
  final SettingsRepository _settings;

  static const _sessionKey = 'sessionUserId';
  static const minPasswordLength = 6;

  User? user;
  bool get isSignedIn => user != null;

  /// Açılışta: kayıtlı oturum varsa o kullanıcıyı geri yükle.
  Future<void> restore() async {
    final id = int.tryParse((await _settings.getAll())[_sessionKey] ?? '');
    user = id == null ? null : await _repo.getById(id);
    await _entries.load(user?.id);
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String passwordAgain,
  }) async {
    if (name.trim().isEmpty) throw AuthException(Tr.auth.errorName);
    _checkEmail(email);
    if (password.length < minPasswordLength) {
      throw AuthException(Tr.auth.errorPasswordShort(minPasswordLength));
    }
    if (password != passwordAgain) throw AuthException(Tr.auth.errorPasswordMismatch);
    await _signIn(await _repo.register(name: name, email: email, password: password));
  }

  Future<void> login({required String email, required String password}) async {
    _checkEmail(email);
    if (password.isEmpty) throw AuthException(Tr.auth.errorPasswordEmpty);
    final u = await _repo.login(email, password);
    if (u == null) throw AuthException(Tr.auth.errorWrong);
    await _signIn(u);
  }

  Future<void> logout() async {
    await _settings.remove(_sessionKey);
    user = null;
    await _entries.load(null);
    notifyListeners();
  }

  Future<void> updateName(String name) async {
    final u = user;
    final clean = name.trim();
    if (u == null || clean.isEmpty) return;
    await _repo.updateName(u.id, clean);
    user = u.copyWith(name: clean);
    notifyListeners();
  }

  /// Hesabı ve tüm kayıtlarını kalıcı olarak siler, sonra çıkış yapar.
  Future<void> deleteAccount() async {
    final u = user;
    if (u == null) return;
    await _repo.delete(u.id);
    await logout();
  }

  Future<void> _signIn(User u) async {
    await _settings.set(_sessionKey, '${u.id}');
    user = u;
    await _entries.load(u.id);
    notifyListeners();
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static void _checkEmail(String email) {
    if (!_emailPattern.hasMatch(email.trim())) throw AuthException(Tr.auth.errorEmail);
  }
}
