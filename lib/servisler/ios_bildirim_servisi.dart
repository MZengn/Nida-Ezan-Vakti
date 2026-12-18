import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';

class IosBildirimServisi {
  static const String appGroupId = 'group.com.nida.ezan_vakti';
  static const String iosWidgetName = 'EzanWidget';

  static Future<void> baslat(FlutterLocalNotificationsPlugin plugin) async {
    if (kIsWeb || !Platform.isIOS) return;

    try {
      await HomeWidget.setAppGroupId(appGroupId);
      final iosImpl = plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (e) {
      debugPrint('IosBildirimServisi.baslat hatasi: $e');
    }
  }

  static Future<void> vakitOzetiBildirimiGonder({
    required FlutterLocalNotificationsPlugin plugin,
    required String sehir,
    required String sonrakiVakit,
    required String kalanSure,
    required int bildirimId,
    bool sesAcik = true,
  }) async {
    if (kIsWeb || !Platform.isIOS) return;

    try {
      const DarwinNotificationDetails iosDetay = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const NotificationDetails detaylar = NotificationDetails(iOS: iosDetay);
      await plugin.show(
        bildirimId,
        '$sehir • $sonrakiVakit Vakti',
        kalanSure.isNotEmpty
            ? 'Kalan süre: $kalanSure'
            : 'Vakit bilgisi güncellendi.',
        detaylar,
      );
    } catch (e) {
      debugPrint('IosBildirimServisi.vakitOzetiBildirimiGonder hatasi: $e');
    }
  }
}