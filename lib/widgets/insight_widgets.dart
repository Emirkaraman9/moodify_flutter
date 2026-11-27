import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../services/insights.dart';
import '../theme/app_theme.dart';
import 'ui/ui.dart';

/// Tek bir öneri kartı: üstte gözlem (kalın), altta öneri.
/// Destek notu farklı renkte ve kalkan ikonuyla gösterilir; diğerleri "içgörü" renginde.
class InsightTile extends StatelessWidget {
  const InsightTile({super.key, required this.insight});

  final Insight insight;

  AppIcons get _icon => switch (insight.kind) {
    InsightKind.support => AppIcons.shield,
    InsightKind.habit || InsightKind.start => AppIcons.calendar,
    InsightKind.rhythm => AppIcons.chart,
    _ => AppIcons.sparkle,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final support = insight.isSupport;
    return Semantics(
      container: true,
      child: AppCard(
        color: support ? c.surfaceMuted : c.insight,
        radius: 20,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(_icon, color: support ? c.primary : c.insightInk, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (support) ...[
                    AppText(upperTr(Tr.insights.supportBadge), variant: TextVariant.overlineSm, color: c.primary),
                    const SizedBox(height: 6),
                  ],
                  AppText(insight.title, variant: TextVariant.bodyStrong),
                  const SizedBox(height: 6),
                  AppText(
                    insight.body,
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
    );
  }
}
