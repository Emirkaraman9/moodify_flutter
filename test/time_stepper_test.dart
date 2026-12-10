import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodify/theme/app_theme.dart';
import 'package:moodify/widgets/settings_widgets.dart';

/// Hatırlatma saati seçicisi: büyük yazı boyutunda "00" yanındaki düğmelerin üstüne taşmasın.
/// (v1.3'te rakam kutusu sabit 56 px idi; telefonda yazı büyükken rakamlar kutudan taşıyordu.)
void main() {
  Future<void> pumpStepper(WidgetTester tester, String value, double scale) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(360, 800), textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: TimeStepper(value: value, onChanged: (_) {}),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final scale in [1.0, 1.3, maxTextScale, 2.0]) {
    for (final value in ['22:00', '00:00', '08:55']) {
      testWidgets('$value, yazı ölçeği $scale: rakamlar kutusuna sığıyor', (tester) async {
        await pumpStepper(tester, value, scale);
        for (final part in value.split(':')) {
          final paragraph = tester.renderObject<RenderParagraph>(find.text(part).first);
          // Metnin ihtiyaç duyduğu genişlik, ona ayrılan kutudan büyük olmamalı (taşma = üst üste binme)
          final needed = paragraph.getMaxIntrinsicWidth(double.infinity);
          expect(needed, lessThanOrEqualTo(paragraph.size.width + 0.5), reason: '"$part" kutusundan taşıyor');
          expect(paragraph.didExceedMaxLines, isFalse);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
