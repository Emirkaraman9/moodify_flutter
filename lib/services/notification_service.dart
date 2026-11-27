import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/tr.dart';

/// Günlük hatırlatıcı (tamamen yerel bildirim; sunucu yok, internet gerekmez).
///
/// Neden saat dilimi paketi? "Her gün 21.00" demek için bildirimi telefonun YEREL saatine
/// göre kurmamız gerekir. `timezone` paketi saat dilimi tablosunu, `flutter_timezone`
/// ise telefonun hangi dilimde olduğunu (ör. Europe/Istanbul) söyler.
class NotificationService {
  NotificationService._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static const _reminderId = 0;
  static const _channelId = 'daily-reminder';
  static bool _initialized = false;

  /// Bildirimler yalnızca telefonda kurulur (Windows'ta tekrarlayan bildirim desteklenmiyor).
  static bool get isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static Future<void> init() async {
    if (!isSupported || _initialized) return;
    tzdata.initializeTimeZones();
    try {
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        // Bildirimde görünen küçük ikon = uygulama ikonu
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // İzni açılışta değil, kullanıcı hatırlatıcıyı açınca isteriz
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _initialized = true;
  }

  /// Bildirim izni var mı? Yoksa kullanıcıya sorar.
  static Future<bool> ensurePermission() async {
    if (!isSupported) return false;
    await init();
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  static Future<void> cancelReminders() async {
    if (!isSupported) return;
    await init();
    await _plugin.cancelAll();
  }

  /// "21:00" → her gün 21:00'de bildirim. Önceki hatırlatıcılar silinir (tek hatırlatıcı).
  static Future<void> scheduleDailyReminder(String time) async {
    if (!isSupported) return;
    await init();
    final parts = time.split(':').map(int.parse).toList();
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(tz.local, now.year, now.month, now.day, parts[0], parts[1]);
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));

    await _plugin.cancelAll();
    await _plugin.zonedSchedule(
      id: _reminderId,
      scheduledDate: next,
      title: Tr.notification.title,
      body: Tr.notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(_channelId, Tr.notification.channel),
        iOS: const DarwinNotificationDetails(),
      ),
      // "inexact": Android pil tasarrufu için birkaç dakika kaydırabilir; özel izin gerektirmez.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      // Sadece saat:dakika eşleşsin → her gün tekrarlar
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Ayarları bildirimlere uygular. Açılmak istendi ama izin verilmediyse `false` döner;
  /// ekran bu durumda anahtarı geri kapatır ve kullanıcıya bilgi verir.
  static Future<bool> applyReminder(bool enabled, String time) async {
    if (!enabled) {
      await cancelReminders();
      return true;
    }
    final granted = await ensurePermission();
    if (!granted) return false;
    await scheduleDailyReminder(time);
    return true;
  }
}
