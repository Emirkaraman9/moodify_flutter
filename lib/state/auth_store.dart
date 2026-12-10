import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../data/entries_repository.dart';
import '../data/models.dart';
import '../l10n/tr.dart';
import '../services/google_auth.dart';
import '../services/reset_code_sender.dart';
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
    ResetCodeSender? resetSender,
    GoogleAuth? googleAuth,
    DateTime Function()? clock,
  }) : _repo = authRepo,
       _settings = settingsRepo,
       _resetSender = resetSender ?? EmailJsResetCodeSender(),
       _google = googleAuth ?? GoogleSignInAuth(),
       _now = clock ?? DateTime.now;

  final EntriesStore _entries;
  final AuthRepository _repo;
  final SettingsRepository _settings;
  final ResetCodeSender _resetSender;
  final GoogleAuth _google;
  final DateTime Function() _now;

  static const _sessionKey = 'sessionUserId';

  // --- Şifre kuralları (EasyMed ile aynı). Girişte eski, kısa şifreler yine kabul edilir.
  static const minPasswordLength = 8;

  /// Harf, rakam ya da boşluk olmayan en az bir karakter (ör. ! ? . * - _ @ #)
  static bool hasSpecialChar(String password) => RegExp(r'[^\p{L}\p{N}\s]', unicode: true).hasMatch(password);

  /// Yeni şifre kurala uymuyorsa kullanıcıya gösterilecek uyarı; uyuyorsa null.
  static String? passwordProblem(String password) {
    if (password.length < minPasswordLength) return Tr.auth.errorPasswordShort(minPasswordLength);
    if (!hasSpecialChar(password)) return Tr.auth.errorPasswordSpecial;
    return null;
  }

  // --- Şifremi unuttum (EasyMed ile aynı sınırlar)
  static const resetCodeMinutes = 15;
  static const resetMaxAttempts = 5;
  static const resetCooldownSeconds = 60;
  static String _resetKey(int userId) => 'passwordReset.$userId';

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
    final problem = passwordProblem(password);
    if (problem != null) throw AuthException(problem);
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

  /// "Google ile devam et": hesap seçilir, aynı e-postalı hesap varsa ona girilir, yoksa açılır.
  /// Kullanıcı pencereyi kapatırsa false döner (hata değil, ekranda bir şey gösterilmez).
  Future<bool> signInWithGoogle() async {
    final GoogleProfile? profile;
    try {
      profile = await _google.signIn();
    } on GoogleAuthException catch (e) {
      throw AuthException(e.message);
    }
    if (profile == null) return false;
    _checkEmail(profile.email);
    await _signIn(await _repo.findOrCreateExternal(name: profile.name, email: profile.email));
    return true;
  }

  Future<void> logout() async {
    await _google.signOut();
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
    await _settings.remove('zodiac.${u.id}'); // hesabın burç seçimi (HoroscopeStore.signKey)
    await _settings.remove(_resetKey(u.id));
    await logout();
  }

  /// "Şifremi unuttum" 1. adım: e-postaya 6 haneli kod gönderir.
  ///
  /// Kodun kendisi saklanmaz; şifre gibi tuzlanıp hash'lenir. Kod 15 dakika geçerlidir,
  /// 60 saniye dolmadan yeni kod gönderilmez (e-posta yağmasın, ücretsiz kota dolmasın).
  Future<void> requestPasswordReset(String email) async {
    _checkEmail(email);
    final u = await _repo.findByEmail(email);
    if (u == null) throw AuthException(Tr.forgot.errorNoAccount);

    final now = _now();
    final last = await _loadReset(u.id);
    if (last != null) {
      final wait = resetCooldownSeconds - now.difference(last.sentAt).inSeconds;
      if (wait > 0) throw AuthException(Tr.forgot.errorWait(wait));
    }

    final code = Random.secure().nextInt(1000000).toString().padLeft(6, '0');
    final salt = AuthRepository.randomSalt();
    try {
      await _resetSender.send(toEmail: u.email, toName: u.name, code: code, minutes: resetCodeMinutes);
    } on ResetCodeSendException catch (e) {
      throw AuthException(e.message);
    }
    // Yeni kod eskisini geçersiz kılar: aynı anda tek geçerli kod
    await _saveReset(
      u.id,
      _ResetState(
        hash: AuthRepository.hashPassword(code, salt, iterations: 2000),
        salt: base64Encode(salt),
        sentAt: now,
        expiresAt: now.add(const Duration(minutes: resetCodeMinutes)),
        attempts: 0,
      ),
    );
  }

  /// "Şifremi unuttum" 2. adım: kod doğruysa şifreyi değiştirir ve giriş yapar.
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordAgain,
  }) async {
    _checkEmail(email);
    final u = await _repo.findByEmail(email);
    final state = u == null ? null : await _loadReset(u.id);
    if (u == null || state == null || !_now().isBefore(state.expiresAt)) {
      throw AuthException(Tr.forgot.errorCodeInvalid);
    }
    if (state.attempts >= resetMaxAttempts) throw AuthException(Tr.forgot.errorTooMany);

    final hash = AuthRepository.hashPassword(code.trim(), base64Decode(state.salt), iterations: 2000);
    if (hash != state.hash) {
      final attempts = state.attempts + 1;
      await _saveReset(u.id, state.copyWith(attempts: attempts));
      final left = resetMaxAttempts - attempts;
      throw AuthException(left > 0 ? Tr.forgot.errorCodeWrong(left) : Tr.forgot.errorTooMany);
    }

    // Kod doğru; şimdi yeni şifreyi kontrol et (kod hakkı harcanmasın diye sonra)
    final problem = passwordProblem(password);
    if (problem != null) throw AuthException(problem);
    if (password != passwordAgain) throw AuthException(Tr.auth.errorPasswordMismatch);

    await _repo.updatePassword(u.id, password);
    await _settings.remove(_resetKey(u.id));
    await _signIn(u);
  }

  Future<_ResetState?> _loadReset(int userId) async {
    final raw = (await _settings.getAll())[_resetKey(userId)];
    if (raw == null) return null;
    try {
      return _ResetState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null; // bozuk kayıt: yokmuş gibi davran
    }
  }

  Future<void> _saveReset(int userId, _ResetState s) => _settings.set(_resetKey(userId), jsonEncode(s.toJson()));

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

/// Bekleyen şifre sıfırlama kodu (settings tablosunda JSON olarak durur).
class _ResetState {
  const _ResetState({
    required this.hash,
    required this.salt,
    required this.sentAt,
    required this.expiresAt,
    required this.attempts,
  });

  final String hash;
  final String salt;
  final DateTime sentAt;
  final DateTime expiresAt;
  final int attempts;

  _ResetState copyWith({int? attempts}) =>
      _ResetState(hash: hash, salt: salt, sentAt: sentAt, expiresAt: expiresAt, attempts: attempts ?? this.attempts);

  Map<String, Object> toJson() => {
    'hash': hash,
    'salt': salt,
    'sentAt': sentAt.toUtc().toIso8601String(),
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'attempts': attempts,
  };

  static _ResetState fromJson(Map<String, dynamic> j) => _ResetState(
    hash: j['hash'] as String,
    salt: j['salt'] as String,
    sentAt: DateTime.parse(j['sentAt'] as String),
    expiresAt: DateTime.parse(j['expiresAt'] as String),
    attempts: j['attempts'] as int,
  );
}
