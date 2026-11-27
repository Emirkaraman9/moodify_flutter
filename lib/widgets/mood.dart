import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n/tr.dart';
import '../theme/app_theme.dart';
import 'ui/ui.dart';

/// Figma'daki yüz ikonları farklı boyutlarda ayrı çizilmiş (çizgi kalınlığı sabit kalsın diye).
/// Daire çapına en yakın çizimi seçiyoruz.
String _faceAsset(int mood, double diameter) {
  final name = switch (mood) {
    3 => 'mood-flat',
    <= 2 => diameter <= 44 ? 'mood-frown-sm' : 'mood-frown',
    _ when diameter <= 44 => 'mood-smile-sm',
    _ when diameter <= 64 => 'mood-smile',
    _ when diameter <= 86 => 'mood-smile-hero',
    _ => 'mood-smile-xl',
  };
  return 'assets/icons/$name.svg';
}

/// Renkli daire içinde çizgi yüz. Yüz, daire çapının %68'i kadar (Figma oranı).
class MoodFace extends StatelessWidget {
  const MoodFace({super.key, required this.mood, this.size = 38, this.showPlus = false, this.background});

  /// null = kayıt yok (boş daire)
  final int? mood;

  /// Dairenin çapı (Figma: 38 şerit, 56 seçici, 70 kahraman, 102 onboarding)
  final double size;

  /// Boş dairede "+" göster (bugün / kayıt eklenebilir gün)
  final bool showPlus;

  /// Daire rengini değiştirmek için (onboarding'deki halka)
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = mood;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background ?? (m != null ? moodColors[m] : c.emptySlot),
        ),
        child: m != null
            ? SvgPicture.asset(
                _faceAsset(m, size),
                width: size * 0.68,
                height: size * 0.68,
                colorFilter: ColorFilter.mode(c.moodInk, BlendMode.srcIn),
              )
            : showPlus
            ? AppIcon(AppIcons.plus, color: c.primary)
            : null,
      ),
    );
  }
}

/// 5'li ruh hali seçici (Zor → Harika). Her seçenek bir "radio" düğmesi gibi davranır;
/// ekran okuyucu "İyi, 4 / 5, seçili" gibi okur. Seçimde hafif titreşim ve yaylanma animasyonu.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.value, required this.onChanged, this.size = 56, this.showFrame = true});

  final int? value;
  final ValueChanged<int> onChanged;

  /// Daire çapı: kayıt ekranında 56, ana sayfadaki hızlı seçimde 44
  final double size;

  /// Seçili öğenin etrafındaki mor çerçeve (Figma "Seçili ruh hali")
  final bool showFrame;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final m in [1, 2, 3, 4, 5])
          Flexible(
            child: Pressable(
              onTap: () => onChanged(m),
              haptic: Haptic.selection,
              pressedOpacity: 0.8,
              selected: value == m,
              semanticLabel: '${Tr.mood(m)}, $m / 5',
              excludeChildSemantics: true,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: size + 12,
                padding: EdgeInsets.symmetric(vertical: showFrame ? 8 : 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: showFrame && value == m ? c.primarySoft : Colors.transparent,
                  border: Border.all(color: showFrame && value == m ? c.primaryBorder : Colors.transparent),
                ),
                child: Column(
                  children: [
                    AnimatedScale(
                      scale: value == m ? 1.08 : 1,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.elasticOut,
                      child: MoodFace(mood: m, size: size),
                    ),
                    const SizedBox(height: 10),
                    AppText(
                      Tr.mood(m),
                      variant: TextVariant.labelSm,
                      color: value == m ? c.primary : c.textMuted,
                      style: value == m ? bold : null,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Renk açıklaması: ● Zor ● Düşük ● Dengeli ● İyi ● Harika (takvim ve yıl pikselleri altında)
class MoodLegend extends StatelessWidget {
  const MoodLegend({super.key, this.center = true, this.dotRadius = 5});

  final bool center;
  final double dotRadius;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: center ? WrapAlignment.center : WrapAlignment.start,
      spacing: 12,
      runSpacing: 6,
      children: [
        for (final m in [1, 2, 3, 4, 5])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: moodColors[m], borderRadius: BorderRadius.circular(dotRadius)),
              ),
              const SizedBox(width: 5),
              AppText(Tr.mood(m), variant: TextVariant.micro, color: context.colors.textMuted),
            ],
          ),
      ],
    );
  }
}
