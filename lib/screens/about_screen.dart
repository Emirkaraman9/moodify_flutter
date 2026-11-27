import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_theme.dart';
import '../widgets/ui/ui.dart';

/// Uygulama sürümü (pubspec.yaml'daki `version: 1.0.0+1` ile aynı tutulmalı)
const appVersion = '1.0.0';

/// Hakkında ve sorumluluk notu (Profil → "Hakkında ve sorumluluk notu")
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sections = [
      (AppIcons.book, Tr.about.whatTitle, Tr.about.whatBody),
      (AppIcons.shield, Tr.about.notTitle, Tr.about.notBody),
      (AppIcons.lockMd, Tr.about.privacyTitle, Tr.about.privacyBody),
      (AppIcons.help, Tr.about.supportTitle, Tr.about.supportBody),
    ];

    return AppScreen(
      bottomSafeArea: true,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: AppIconButton(
            icon: AppIcons.back,
            variant: IconButtonVariant.plain,
            label: Tr.entry.back,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        ScreenHeader(title: Tr.about.title, subtitle: Tr.about.subtitle),
        for (final (icon, title, body) in sections) ...[
          AppCard(
            color: icon == AppIcons.shield ? c.surfaceMuted : c.surface,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(icon, color: c.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(header: true, child: AppText(title, variant: TextVariant.bodyStrong)),
                      const SizedBox(height: 6),
                      AppText(
                        body,
                        variant: TextVariant.bodySm,
                        color: c.textMuted,
                        style: const TextStyle(height: 19 / 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        const SizedBox(height: 10),
        AppText(Tr.about.version(appVersion), variant: TextVariant.micro, color: c.textMuted, align: TextAlign.center),
      ],
    );
  }
}
