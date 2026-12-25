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

  static String bildirimGovdesiOlustur({
    required String mesaj,
    String kalanSure = '',
  }) {
    final temizMesaj = mesaj.trim();
    final temizSure = kalanSure.trim();
    final sureEk = temizSure.isNotEmpty ? ' • Kalan: $temizSure' : '';
    final taban = temizMesaj.isNotEmpty ? temizMesaj : 'Vakit bilgisi güncellendi';
    return '$taban$sureEk 🕌';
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
      final DarwinNotificationDetails iosDetay = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: sesAcik,
        threadIdentifier: 'nida_vakit_ozeti',
      );

      final NotificationDetails detaylar = NotificationDetails(iOS: iosDetay);
      final baslik = '$sehir • $sonrakiVakit Vakti 🕌';
      final govde = bildirimGovdesiOlustur(
        mesaj: kalanSure.isNotEmpty
            ? 'Vakit yaklaşiyor'
            : 'Vakit bilgisi güncellendi',
        kalanSure: kalanSure,
      );

      await plugin.show(
        bildirimId,
        baslik,
        govde,
        detaylar,
      );
    } catch (e) {
      debugPrint('IosBildirimServisi.vakitOzetiBildirimiGonder hatasi: $e');
    }
  }
}import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bildirim_servisi.dart';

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

  static String bildirimGovdesiOlustur({
    required String mesaj,
    String kalanSure = '',
  }) {
    final temizMesaj = mesaj.trim();
    final temizSure = kalanSure.trim();
    final sureEk = temizSure.isNotEmpty ? ' • Kalan: $temizSure' : '';
    final taban = temizMesaj.isNotEmpty ? temizMesaj : 'Vakit bilgisi güncellendi';
    return '$taban$sureEk 🕌';
  }

  static Future<void> vakitOzetiBildirimiGonder({
    required FlutterLocalNotificationsPlugin plugin,
    required String sehir,
    required String sonrakiVakit,
    required String kalanSure,
    required int bildirimId,
    bool sesAcik = true,
    String? sesId,
  }) async {
    if (kIsWeb || !Platform.isIOS) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final kayitli = prefs.getString(BildirimServisi.bildirimSesiKey);
      final adaySes = sesId ?? kayitli ?? BildirimServisi.varsayilanSesId;
      final aktifSesId = BildirimServisi.sesSecenekleri.containsKey(adaySes)
          ? adaySes
          : BildirimServisi.varsayilanSesId;

      final DarwinNotificationDetails iosDetay = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: sesAcik,
        sound: sesAcik ? '$aktifSesId.caf' : null,
        threadIdentifier: 'nida_vakit_ozeti',
      );

      final NotificationDetails detaylar = NotificationDetails(iOS: iosDetay);
      final baslik = '$sehir • $sonrakiVakit Vakti 🕌';
      final govde = bildirimGovdesiOlustur(
        mesaj: kalanSure.isNotEmpty
            ? 'Vakit yaklaşiyor'
            : 'Vakit bilgisi güncellendi',
        kalanSure: kalanSure,
      );

      await plugin.show(
        bildirimId,
        baslik,
        govde,
        detaylar,
      );
    } catch (e) {
      debugPrint('IosBildirimServisi.vakitOzetiBildirimiGonder hatasi: $e');
    }
  }
}