import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../theme/app_theme.dart';
import 'app_icon.dart';
import 'app_text.dart';
import 'layout.dart';
import 'pressable.dart';

/// Yükleniyor / hata / boş durumları için ortak görünüm.
/// Kural gereği her ekran bu üç durumu gösterebilmeli; tek widget olunca hepsi tutarlı görünür.
/// Boş ve hata durumunda Figma'daki "duygu halkası" stilinde küçük bir illüstrasyon var.
class StateView extends StatelessWidget {
  const StateView.loading({super.key})
    : _kind = _Kind.loading,
      title = null,
      message = null,
      icon = null,
      onRetry = null;

  const StateView.error({super.key, this.message, this.onRetry}) : _kind = _Kind.error, title = null, icon = null;

  const StateView.empty({super.key, required String this.title, this.message, this.icon})
    : _kind = _Kind.empty,
      onRetry = null;

  final _Kind _kind;
  final String? title;
  final String? message;
  final AppIcons? icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (_kind == _Kind.loading) {
      return Semantics(
        label: Tr.common.loading,
        child: SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator(color: c.primary)),
        ),
      );
    }
    final isError = _kind == _Kind.error;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 300),
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: Container(
        constraints: const BoxConstraints(minHeight: 200),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Rings(
              outer: const Size(84, 76),
              inner: const Size(60, 56),
              child: AppIcon(isError ? AppIcons.help : (icon ?? AppIcons.sparkle), color: c.primary, size: 26),
            ),
            const SizedBox(height: 14),
            AppText(isError ? Tr.common.errorTitle : title!, variant: TextVariant.heading, align: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 6),
              AppText(message!, variant: TextVariant.bodySm, color: c.textMuted, align: TextAlign.center),
            ],
            if (isError && onRetry != null) ...[
              const SizedBox(height: 16),
              Pressable(
                onTap: onRetry,
                child: Container(
                  constraints: const BoxConstraints(minHeight: minTouch),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(Radii.button)),
                  child: AppText(Tr.common.retry, variant: TextVariant.label, color: c.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _Kind { loading, error, empty }

/// Ekranın altında kısa bilgi mesajı ("Kayıt silindi.")
void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tek butonlu bilgi penceresi
Future<void> showInfoDialog(BuildContext context, String title, [String? body]) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(Tr.profile.ok))],
    ),
  );
}

/// "Emin misin?" penceresi. Onaylanırsa true döner.
/// `destructive: true` → onay butonu kırmızı (silme gibi geri alınamaz işlemler).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  required String confirmLabel,
  String? cancelLabel,
  bool destructive = false,
}) async {
  final c = context.colors;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel ?? Tr.profile.cancel, style: TextStyle(color: c.textMuted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel,
            style: TextStyle(color: destructive ? c.danger : c.primary, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Alttan açılan seçenek listesi (ör. "Hangi biçimde aktaralım?"). Seçilen değeri döner.
Future<T?> showChoiceSheet<T>(BuildContext context, {required String title, required List<(T, String)> options}) {
  return showModalBottomSheet<T>(
    context: context,
    builder: (ctx) {
      final c = ctx.colors;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Spacing.screen, 0, Spacing.screen, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppText(title, variant: TextVariant.heading),
              const SizedBox(height: 12),
              for (final (value, label) in options)
                Pressable(
                  onTap: () => Navigator.pop(ctx, value),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    alignment: Alignment.centerLeft,
                    child: AppText(
                      label,
                      variant: TextVariant.bodyStrong,
                      color: c.primary,
                      style: const TextStyle(fontSize: 15),
                    ),
                  ),
                ),
              Pressable(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  alignment: Alignment.centerLeft,
                  child: AppText(Tr.profile.cancel, variant: TextVariant.body, color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
