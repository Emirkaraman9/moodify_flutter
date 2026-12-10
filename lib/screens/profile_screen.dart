import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../navigation.dart';
import '../services/export_service.dart';
import '../services/lock_service.dart';
import '../services/notification_service.dart';
import '../state/auth_store.dart';
import '../state/entries_store.dart';
import '../state/horoscope_store.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/horoscope_widgets.dart';
import '../widgets/settings_widgets.dart';
import '../widgets/ui/ui.dart';

enum _Open { reminder, theme }

/// Profil + Ayarlar (Figma "06 · Profil")
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editingName = false;
  final _nameDraft = TextEditingController();
  _Open? _open;
  bool _busy = false;

  SettingsStore get _settings => context.read<SettingsStore>();
  AuthStore get _auth => context.read<AuthStore>();
  EntriesStore get _entries => context.read<EntriesStore>();

  @override
  void dispose() {
    _nameDraft.dispose();
    super.dispose();
  }

  void _toggle(_Open section) => setState(() => _open = _open == section ? null : section);

  String _themeLabel(ThemePreference t) => switch (t) {
    ThemePreference.system => Tr.profile.themeSystem,
    ThemePreference.light => Tr.profile.themeLight,
    ThemePreference.dark => Tr.profile.themeDark,
  };

  // --- İsim
  Future<void> _saveName() async {
    await _auth.updateName(_nameDraft.text); // boş bırakılırsa eski isim kalır
    setState(() => _editingName = false);
  }

  // --- Hatırlatıcı
  Future<void> _setReminder(bool enabled, [String? time]) async {
    final t = time ?? _settings.reminderTime;
    if (enabled && !NotificationService.isSupported) {
      // Bilgisayarda bildirim kurulamıyor; ayar yine kaydedilir, telefonda çalışır
      showSnack(context, Tr.profile.reminderUnsupported);
    } else {
      final ok = await NotificationService.applyReminder(enabled, t);
      if (!ok) {
        await _settings.setReminder(enabled: false);
        if (mounted) await showInfoDialog(context, Tr.profile.reminder, Tr.profile.notificationDenied);
        return;
      }
    }
    await _settings.setReminder(enabled: enabled, time: t);
    if (enabled && mounted) setState(() => _open = _Open.reminder);
  }

  // --- Kilit: açmak ve kapatmak için kimlik doğrulaması gerekir
  Future<void> _setLock(bool enabled) async {
    if (enabled && !await LockService.canUseLock()) {
      if (mounted) await showInfoDialog(context, Tr.profile.lock, Tr.profile.lockUnavailable);
      return;
    }
    if (await LockService.authenticate()) await _settings.setLockEnabled(enabled);
  }

  // --- Dışa aktar
  Future<void> _export() async {
    if (_entries.entries.isEmpty) return showInfoDialog(context, Tr.profile.export, Tr.profile.exportEmpty);
    final format = await showChoiceSheet<ExportFormat>(
      context,
      title: Tr.profile.exportTitle,
      options: [(ExportFormat.json, Tr.profile.exportJson), (ExportFormat.csv, Tr.profile.exportCsv)],
    );
    if (format == null) return;
    try {
      final savedPath = await exportData(format, _entries.entries, _entries.tags);
      if (savedPath != null && mounted) showSnack(context, Tr.profile.exportSaved(savedPath));
    } catch (_) {
      if (mounted) await showInfoDialog(context, Tr.common.errorTitle, Tr.profile.exportError);
    }
  }

  // --- Demo verisi / tümünü sil
  Future<void> _demo() async {
    final ok = await showConfirmDialog(
      context,
      title: Tr.profile.demoConfirmTitle,
      body: Tr.profile.demoConfirmBody,
      confirmLabel: Tr.profile.demoConfirm,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await _entries.loadDemo();
      haptic(Haptic.success);
      if (mounted) showSnack(context, Tr.profile.demoDone);
    } catch (_) {
      if (mounted) await showInfoDialog(context, Tr.common.errorTitle);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteAll() async {
    final ok = await showConfirmDialog(
      context,
      title: Tr.profile.deleteAllTitle,
      body: Tr.profile.deleteAllBody,
      confirmLabel: Tr.profile.deleteAllConfirm,
      destructive: true,
    );
    if (!ok) return;
    await _entries.clearAll();
    haptic(Haptic.success);
    if (mounted) showSnack(context, Tr.profile.deleteAllDone);
  }

  // --- Hesap
  Future<void> _logout() async {
    final ok = await showConfirmDialog(
      context,
      title: Tr.profile.logoutTitle,
      body: Tr.profile.logoutBody,
      confirmLabel: Tr.profile.logout,
    );
    if (!ok || !mounted) return;
    await _auth.logout(); // kök widget Giriş Yap ekranına geçer
  }

  Future<void> _deleteAccount() async {
    final ok = await showConfirmDialog(
      context,
      title: Tr.profile.deleteAccountTitle,
      body: Tr.profile.deleteAccountBody,
      confirmLabel: Tr.profile.deleteAccountConfirm,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _auth.deleteAccount();
    haptic(Haptic.success);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.watch<SettingsStore>();
    final user = context.watch<AuthStore>().user;
    final entryCount = context.watch<EntriesStore>().entries.length;
    final zodiac = context.watch<HoroscopeStore>().sign;

    return AppScreen(
      children: [
        ScreenHeader(title: Tr.profile.title, subtitle: Tr.profile.subtitle),

        // Kişisel alan kartı
        AppCard(
          color: c.primarySoft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(Tr.profile.personalOverline, variant: TextVariant.overlineSm, color: c.primary),
                      if (_editingName) ...[
                        const SizedBox(height: 10),
                        AppTextField(
                          controller: _nameDraft,
                          placeholder: Tr.profile.namePlaceholder,
                          autofocus: true,
                          maxLength: 40,
                          onSubmitted: (_) => _saveName(),
                        ),
                        const SizedBox(height: 10),
                        AppButton(label: Tr.profile.saveName, onPressed: _saveName),
                      ] else ...[
                        const SizedBox(height: 8),
                        AppText(user?.name ?? '', variant: TextVariant.displayXs),
                        const SizedBox(height: 4),
                        AppText(user?.email ?? '', variant: TextVariant.caption, color: c.textMuted),
                        const SizedBox(height: 2),
                        AppText(Tr.profile.memberSummary(entryCount), variant: TextVariant.caption, color: c.textMuted),
                      ],
                    ],
                  ),
                ),
                if (!_editingName)
                  AppIconButton(
                    icon: AppIcons.pencil,
                    variant: IconButtonVariant.plain,
                    label: Tr.profile.editName,
                    onPressed: () => setState(() {
                      _nameDraft.text = user?.name ?? '';
                      _editingName = true;
                    }),
                  ),
              ],
            ),
          ),
        ),

        // Tercihler
        const SizedBox(height: 26),
        SectionHeader(title: Tr.profile.preferences),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              SettingsRow(
                icon: AppIcons.bellSm,
                title: Tr.profile.reminder,
                subtitle: s.reminderEnabled ? Tr.profile.reminderAt(s.reminderTime) : Tr.profile.reminderOff,
                onTap: s.reminderEnabled ? () => _toggle(_Open.reminder) : null,
                trailing: AppSwitch(value: s.reminderEnabled, onChanged: _setReminder, label: Tr.profile.reminder),
                expanded: _open == _Open.reminder && s.reminderEnabled
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(Tr.profile.reminderTimeTitle, variant: TextVariant.labelSm, color: c.textMuted),
                          const SizedBox(height: 8),
                          TimeStepper(value: s.reminderTime, onChanged: (t) => _setReminder(true, t)),
                        ],
                      )
                    : null,
              ),
              SettingsRow(
                icon: AppIcons.lockMd,
                title: Tr.profile.lock,
                subtitle: Tr.profile.lockHint,
                trailing: AppSwitch(value: s.lockEnabled, onChanged: _setLock, label: Tr.profile.lock),
              ),
              SettingsRow(icon: AppIcons.download, title: Tr.profile.export, onTap: _export),
              SettingsRow(
                icon: AppIcons.sun,
                title: Tr.profile.appearance,
                value: _themeLabel(s.theme),
                onTap: () => _toggle(_Open.theme),
                expanded: _open == _Open.theme
                    ? SegmentedControl<ThemePreference>(
                        value: s.theme,
                        onChanged: s.setTheme,
                        options: [for (final t in ThemePreference.values) SegmentOption(t, _themeLabel(t))],
                      )
                    : null,
              ),
              SettingsRow(
                icon: AppIcons.sparkle,
                title: Tr.horoscope.profileRow,
                value: zodiac?.label ?? Tr.horoscope.notSelected,
                onTap: () => pickZodiac(context),
              ),
              SettingsRow(icon: AppIcons.help, title: Tr.profile.help, onTap: () => openAbout(context), last: true),
            ],
          ),
        ),

        // Veriler
        const SizedBox(height: 26),
        SectionHeader(title: Tr.profile.dataTitle),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              SettingsRow(
                icon: AppIcons.sparkle,
                title: Tr.profile.demo,
                subtitle: Tr.profile.demoHint,
                onTap: _busy ? null : _demo,
                value: _busy ? Tr.common.loading : null,
              ),
              SettingsRow(
                icon: AppIcons.trash,
                title: Tr.profile.deleteAll,
                subtitle: Tr.profile.deleteAllHint,
                onTap: _deleteAll,
                danger: true,
                last: true,
              ),
            ],
          ),
        ),

        // Hesap
        const SizedBox(height: 26),
        SectionHeader(title: Tr.profile.accountTitle),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              SettingsRow(icon: AppIcons.logout, title: Tr.profile.logout, subtitle: user?.email, onTap: _logout),
              SettingsRow(
                icon: AppIcons.trash,
                title: Tr.profile.deleteAccount,
                subtitle: Tr.profile.deleteAccountHint,
                onTap: _deleteAccount,
                danger: true,
                last: true,
              ),
            ],
          ),
        ),

        // Sorumluluk notu
        const SizedBox(height: 20),
        AppCard(
          color: c.surfaceMuted,
          radius: 20,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(AppIcons.shield, color: c.insightInk),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(Tr.profile.disclaimerTitle, variant: TextVariant.bodyStrong),
                    const SizedBox(height: 8),
                    AppText(
                      Tr.profile.disclaimerBody,
                      variant: TextVariant.labelSm,
                      color: c.textMuted,
                      style: const TextStyle(fontSize: 11, height: 15 / 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
