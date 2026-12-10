import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_repository.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../state/auth_store.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/ui.dart';

/// Şifremi unuttum: 2 adım (EasyMed'deki akışın aynısı).
///  1) E-posta yazılır → e-postaya 6 haneli kod gider
///  2) Kod + yeni şifre girilir → şifre değişir ve kullanıcı otomatik giriş yapar
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  /// Giriş ekranında yazılmış e-posta (varsa) buraya taşınır
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail.trim());
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();

  int _step = 1;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  /// "Kodu tekrar gönder" için geri sayım (saniye)
  int _resendIn = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _passwordAgain.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = AuthStore.resetCooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _resendIn <= 1) {
        t.cancel();
        if (mounted) setState(() => _resendIn = 0);
        return;
      }
      setState(() => _resendIn--);
    });
  }

  /// Yükleniyor göstergesi + hata mesajı yönetimi tek yerde
  Future<bool> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = Tr.auth.errorUnknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    return false;
  }

  Future<void> _sendCode({bool resend = false}) async {
    final ok = await _run(() => context.read<AuthStore>().requestPasswordReset(_email.text));
    if (!ok || !mounted) return;
    _startCountdown();
    if (resend) {
      showSnack(context, Tr.forgot.resent);
    } else {
      setState(() => _step = 2);
    }
  }

  Future<void> _reset() async {
    if (!RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) {
      setState(() => _error = Tr.forgot.errorCodeFormat);
      return;
    }
    final auth = context.read<AuthStore>();
    final shell = context.read<ShellController>();
    final ok = await _run(
      () => auth.confirmPasswordReset(
        email: _email.text,
        code: _code.text,
        password: _password.text,
        passwordAgain: _passwordAgain.text,
      ),
    );
    if (!ok || !mounted) return;
    haptic(Haptic.success);
    shell.goTo(Tabs.home);
    // Giriş yapıldı: kök ekran kendiliğinden Ana Sayfa'ya geçer, bu sayfayı kapat
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).popUntil((r) => r.isFirst);
    messenger?.showSnackBar(SnackBar(content: Text(Tr.forgot.done)));
  }

  void _back() {
    if (_step == 2) {
      setState(() {
        _step = 1;
        _error = null;
        _code.clear();
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _passwordToggle(BuildContext context) => Pressable(
    onTap: () => setState(() => _showPassword = !_showPassword),
    semanticLabel: _showPassword ? Tr.auth.hidePassword : Tr.auth.showPassword,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: AppText(
        _showPassword ? Tr.auth.hide : Tr.auth.show,
        variant: TextVariant.labelSm,
        color: context.colors.primary,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final email = AuthRepository.normalizeEmail(_email.text);

    return PopScope(
      canPop: _step == 1, // 2. adımda geri tuşu önce 1. adıma döner
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AppScreen(
        bottomSafeArea: true,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: AppIconButton(
              icon: AppIcons.back,
              variant: IconButtonVariant.plain,
              label: Tr.entry.back,
              onPressed: _back,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            header: true,
            child: AppText(
              _step == 1 ? Tr.forgot.title : Tr.forgot.codeTitle,
              variant: TextVariant.display,
              style: const TextStyle(fontSize: 26, height: 34 / 26),
            ),
          ),
          const SizedBox(height: 6),
          AppText(
            _step == 1 ? Tr.forgot.body : Tr.forgot.codeBody(email, AuthStore.resetCodeMinutes),
            variant: TextVariant.body,
            color: c.textMuted,
          ),
          const SizedBox(height: 22),

          if (_step == 1)
            AppTextField(
              controller: _email,
              placeholder: Tr.auth.email,
              maxLength: 120,
              autofocus: widget.initialEmail.isEmpty,
              keyboardType: TextInputType.emailAddress,
              textCapitalization: TextCapitalization.none,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _sendCode(),
            )
          else ...[
            AppTextField(
              controller: _code,
              placeholder: Tr.forgot.code,
              maxLength: 6,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.oneTimeCode],
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _password,
              placeholder: Tr.forgot.newPassword,
              maxLength: 64,
              obscureText: !_showPassword,
              textCapitalization: TextCapitalization.none,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              trailing: _passwordToggle(context),
            ),
            const SizedBox(height: 10),
            AppTextField(
              controller: _passwordAgain,
              placeholder: Tr.forgot.newPasswordAgain,
              maxLength: 64,
              obscureText: !_showPassword,
              textCapitalization: TextCapitalization.none,
              keyboardType: TextInputType.visiblePassword,
              autofillHints: const [AutofillHints.newPassword],
              onSubmitted: (_) => _reset(),
            ),
            const SizedBox(height: 8),
            AppText(Tr.auth.passwordRule(AuthStore.minPasswordLength), variant: TextVariant.micro, color: c.textMuted),
          ],

          // Hata mesajı (ekran okuyucu da hemen okusun)
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: AppText(_error!, variant: TextVariant.labelSm, color: c.danger),
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: _step == 1 ? Tr.forgot.sendCta : Tr.forgot.resetCta,
            onPressed: _step == 1 ? _sendCode : _reset,
            loading: _busy,
          ),
          if (_step == 2) ...[
            const SizedBox(height: 8),
            AppButton(
              label: _resendIn > 0 ? Tr.forgot.resendIn(_resendIn) : Tr.forgot.resend,
              variant: ButtonVariant.ghost,
              disabled: _resendIn > 0 || _busy,
              onPressed: () => _sendCode(resend: true),
            ),
            Center(
              child: Pressable(
                onTap: _back,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: AppText(Tr.forgot.changeEmail, variant: TextVariant.label, color: c.primary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
