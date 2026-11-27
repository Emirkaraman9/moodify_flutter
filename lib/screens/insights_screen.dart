import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/tr.dart';
import '../services/insights.dart';
import '../state/entries_store.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/insight_widgets.dart';
import '../widgets/ui/ui.dart';

/// "Senin için": tüm kişisel öneriler (Ana Sayfa → Senin için → Tümü)
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.watch<EntriesStore>();
    final reminderOn = context.select<SettingsStore, bool>((s) => s.reminderEnabled);
    final insights = buildInsights(store.entries, store.tags, reminderOn: reminderOn);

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
        ScreenHeader(title: Tr.insights.title, subtitle: Tr.insights.subtitle),
        for (final i in insights) ...[InsightTile(insight: i), const SizedBox(height: 12)],
        const SizedBox(height: 8),
        AppText(Tr.insights.footer, variant: TextVariant.caption, color: c.textMuted),
        const SizedBox(height: 16),
      ],
    );
  }
}
