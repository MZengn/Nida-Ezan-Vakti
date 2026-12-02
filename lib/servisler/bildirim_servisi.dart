import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BildirimServisi {
  static final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> baslat() async {
    if (kIsWeb) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await plugin.initialize(initializationSettings);

    if (Platform.isAndroid) {
      final androidImplementation = plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidImplementation?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      final iosImplementation = plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      await iosImplementation?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  static Future<void> alarmBildirimiGonder({
    required String vakitAdi,
    required String mesaj,
    required int bildirimId,
    bool bildirimlerAktif = true,
    bool? sesAktifOverride,
  }) async {
    if (kIsWeb || !bildirimlerAktif) return;

    final prefs = await SharedPreferences.getInstance();
    final bool sesAcik =
        sesAktifOverride ?? (prefs.getBool('bildirimSesiAktif') ?? true);

    final String kanalId =
        sesAcik ? 'namaz_alarm_kanal_sesli' : 'namaz_alarm_kanal_sessiz';
    final String kanalAdi =
        sesAcik ? 'Namaz Alarmları (Sesli)' : 'Namaz Alarmları (Sessiz)';

    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      kanalId,
      kanalAdi,
      channelDescription: 'Namaz vakitlerine kalan süre ve vakit giriş uyarıları',
      importance: Importance.max,
      priority: Priority.high,
      playSound: sesAcik,
      enableVibration: true,
    );

    final DarwinNotificationDetails iosDetay = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: sesAcik,
    );

    final NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iosDetay,
    );

    await plugin.show(
      bildirimId,
      '$vakitAdi Vakti Bildirimi',
      mesaj,
      platformChannelSpecifics,
    );
  }
}