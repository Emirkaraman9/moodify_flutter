import 'package:flutter/material.dart';

import 'screens/about_screen.dart';
import 'screens/entry_detail_screen.dart';
import 'screens/entry_form_screen.dart';
import 'screens/horoscope_screen.dart';
import 'screens/insights_screen.dart';

/// Ekranlar arası geçişler tek yerde. Ekranlar `Navigator.push(...)` ayrıntısını bilmez,
/// sadece `openEntryForm(context, date: ...)` der. (Expo'daki `router.push` karşılığı.)

/// Alt sekmeler: Ana Sayfa(0) · Günlüğüm(1) · İstatistikler(2) · Profil(3)
class ShellController extends ValueNotifier<int> {
  ShellController() : super(0);

  void goTo(int tab) => value = tab;
}

class Tabs {
  static const home = 0;
  static const journal = 1;
  static const stats = 2;
  static const profile = 3;
}

/// Kayıt ekle / düzenle (Figma "03 · Ruh halini kaydet").
///  id       → bu kaydı düzenle
///  date     → bu gün için kayıt (o gün kayıt varsa onu düzenler)
///  mood     → ana sayfadaki hızlı seçimden gelen ruh hali
///  focusNote→ not alanına odaklan
Future<void> openEntryForm(BuildContext context, {int? id, String? date, int? mood, bool focusNote = false}) {
  return Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true, // alttan açılan "modal" ekran
      builder: (_) => EntryFormScreen(id: id, date: date, initialMood: mood, focusNote: focusNote),
    ),
  );
}

Future<void> openEntryDetail(BuildContext context, int id) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => EntryDetailScreen(id: id)));
}

Future<void> openAbout(BuildContext context) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutScreen()));
}

Future<void> openHoroscope(BuildContext context) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HoroscopeScreen()));
}

Future<void> openInsights(BuildContext context) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InsightsScreen()));
}
