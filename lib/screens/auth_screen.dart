import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_repository.dart';
import '../l10n/tr.dart';
import '../navigation.dart';
import '../state/auth_store.dart';
import '../theme/app_theme.dart';
import '../widgets/mood.dart';
import '../widgets/ui/ui.dart';

enum _Mode { login, register }

/// Giriş Yap / Üye Ol (onboarding'in görsel diliyle).
/// Tek ekran, üstteki seçiciyle iki form arasında geçilir. Başarılı olunca kök widget
/// (`_RootGate`) kullanıcı giriş yaptığını görür ve kendiliğinden Ana Sayfa'ya geçer.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _Mode _mode = _Mode.register;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  bool get _isRegister => _mode == _Mode.register;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _passwordAgain.dispose();
    super.dispose();
  }

  void _switchMode(_Mode mode) => setState(() {
    _mode = mode;
    _error = null;
    _password.clear();
    _passwordAgain.clear();
  });

  Future<void> _submit() async {
    FocusScope.of(context).unfocus(); // klavyeyi kapat
    setState(() {
      _busy = true;
      _error = null;
    });
    final auth = context.read<AuthStore>();
    try {
      if (_isRegister) {
        await auth.register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          passwordAgain: _passwordAgain.text,
        );
      } else {
        await auth.login(email: _email.text, password: _password.text);
      }
      haptic(Haptic.success);
      if (mounted) context.read<ShellController>().goTo(Tabs.home); // her girişte Ana Sayfa'dan başla
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = Tr.auth.errorUnknown);
    } finally {
      if (mounted) setState(() => _busy = false);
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
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: AutofillGroup(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Spacing.screen, 21, Spacing.screen, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo
                AppText(
                  Tr.appName,
                  color: c.primary,
                  align: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 28, height: 36 / 28),
                ),
                const SizedBox(height: 4),
                AppText(
                  Tr.onboarding.tagline,
                  variant: TextVariant.overline,
                  color: c.textMuted,
                  align: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Rings(
                    outer: const Size(132, 112),
                    inner: const Size(106, 100),
                    child: MoodFace(mood: 5, size: 72, background: c.ringCore),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: AppText(
                    _isRegister ? Tr.auth.registerTitle : Tr.auth.loginTitle,
                    variant: TextVariant.display,
                    align: TextAlign.center,
                    style: const TextStyle(fontSize: 26, height: 34 / 26),
                  ),
                ),
                const SizedBox(height: 6),
                AppText(
                  _isRegister ? Tr.auth.registerBody : Tr.auth.loginBody,
                  variant: TextVariant.body,
                  color: c.textMuted,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 22),

                SegmentedControl<_Mode>(
                  value: _mode,
                  onChanged: _switchMode,
                  options: [
                    SegmentOption(_Mode.register, Tr.auth.registerTab),
                    SegmentOption(_Mode.login, Tr.auth.loginTab),
                  ],
                ),
                const SizedBox(height: 16),

                // Form alanları
                if (_isRegister) ...[
                  AppTextField(
                    controller: _name,
                    placeholder: Tr.auth.name,
                    maxLength: 40,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                  ),
                  const SizedBox(height: 10),
                ],
                AppTextField(
                  controller: _email,
                  placeholder: Tr.auth.email,
                  maxLength: 120,
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  autofillHints: const [AutofillHints.email],
                ),
                const SizedBox(height: 10),
                AppTextField(
                  controller: _password,
                  placeholder: _isRegister ? Tr.auth.passwordNew(AuthStore.minPasswordLength) : Tr.auth.password,
                  maxLength: 64,
                  obscureText: !_showPassword,
                  textCapitalization: TextCapitalization.none,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: _isRegister ? TextInputAction.next : TextInputAction.done,
                  autofillHints: [_isRegister ? AutofillHints.newPassword : AutofillHints.password],
                  onSubmitted: _isRegister ? null : (_) => _submit(),
                  trailing: _passwordToggle(context),
                ),
                if (_isRegister) ...[
                  const SizedBox(height: 10),
                  AppTextField(
                    controller: _passwordAgain,
                    placeholder: Tr.auth.passwordAgain,
                    maxLength: 64,
                    obscureText: !_showPassword,
                    textCapitalization: TextCapitalization.none,
                    keyboardType: TextInputType.visiblePassword,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => _submit(),
                  ),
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
                  label: _isRegister ? Tr.auth.registerCta : Tr.auth.loginCta,
                  onPressed: _submit,
                  loading: _busy,
                ),
                const SizedBox(height: 8),
                Center(
                  child: Pressable(
                    onTap: () => _switchMode(_isRegister ? _Mode.login : _Mode.register),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: AppText(
                        _isRegister ? Tr.auth.toLogin : Tr.auth.toRegister,
                        variant: TextVariant.label,
                        color: c.primary,
                        align: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
