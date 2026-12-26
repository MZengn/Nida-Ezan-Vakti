import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class BildirimServisi {
  static final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();

  static const MethodChannel _nativeChannel =
      MethodChannel('com.nida.ezan_vakti/bildirim_widget');

  static const int kaliciSayacBildirimId = 8801;
  static const String _kaliciKanalId = 'nida_kalici_vakit_sayaci_v33';
  static const String _kaliciKanalAdi = 'Vakit Sayaç Şeridi';
  static const String _camiIkonAdi = 'ic_cami_siluet';
  static const String _kanalSurumu = 'v5';
  static bool _tzHazir = false;

  static const String bildirimSesiKey = 'bildirimSesiSecimi';
  static const String ozelSesKullanKey = 'ozelBildirimSesiKullan';
  static const String varsayilanSesId = 'varsayilan';

  static const Map<String, String> sesSecenekleri = {
    'varsayilan': 'Cihaz Varsayılan Sesi',
    'bildirimsesi1': 'Bildirim Sesi 1',
    'bildirimsesi2': 'Bildirim Sesi 2',
    'bildirimsesi3': 'Bildirim Sesi 3',
    'bildirimsesi4': 'Bildirim Sesi 4',
  };

  static bool _ozelSesMi(String sesId) =>
      sesId == 'bildirimsesi1' ||
      sesId == 'bildirimsesi2' ||
      sesId == 'bildirimsesi3' ||
      sesId == 'bildirimsesi4';

  static Future<String> seciliSesiGetir() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitli = prefs.getString(bildirimSesiKey);
    if (kayitli != null && sesSecenekleri.containsKey(kayitli)) {
      return kayitli;
    }
    return varsayilanSesId;
  }

  static Future<void> seciliSesiKaydet(String sesId) async {
    if (!sesSecenekleri.containsKey(sesId)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(bildirimSesiKey, sesId);
    await prefs.setBool(ozelSesKullanKey, _ozelSesMi(sesId));
  }

  static String kanalIdOlustur({required bool sesAcik, required String sesId}) {
    if (!sesAcik) return 'namaz_alarm_sessiz_$_kanalSurumu';
    if (_ozelSesMi(sesId)) return 'namaz_alarm_${sesId}_$_kanalSurumu';
    return 'namaz_alarm_varsayilan_$_kanalSurumu';
  }

  static Future<void> _androidKanaliniHazirla({
    required bool sesAcik,
    required String sesId,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final ozelSes = sesAcik && _ozelSesMi(sesId);
    final etiket = sesSecenekleri[sesId] ?? 'Cihaz Varsayılan Sesi';
    final kanalId = kanalIdOlustur(sesAcik: sesAcik, sesId: sesId);
    final kanalAdi = !sesAcik
        ? 'Namaz Alarmları (Sessiz)'
        : 'Namaz Alarmları ($etiket)';

    try {
      await _nativeChannel.invokeMethod('alarmKanaliniHazirla', {
        'kanalId': kanalId,
        'kanalAdi': kanalAdi,
        'rawSesAdi': ozelSes ? sesId : null,
        'sesAcik': sesAcik,
        'yenidenOlustur': false,
      });
    } catch (e) {
      debugPrint('alarmKanaliniHazirla hatasi: $e');
    }
  }

  static NotificationDetails _bildirimDetayiOlustur({
    required bool sesAcik,
    required String sesId,
    String? threadIdentifier,
  }) {
    final ozelSes = sesAcik && _ozelSesMi(sesId);
    final etiket = sesSecenekleri[sesId] ?? 'Cihaz Varsayılan Sesi';
    final kanalId = kanalIdOlustur(sesAcik: sesAcik, sesId: sesId);

    final androidDetay = AndroidNotificationDetails(
      kanalId,
      !sesAcik ? 'Namaz Alarmları (Sessiz)' : 'Namaz Alarmları ($etiket)',
      channelDescription: 'Namaz vakitlerine kalan süre ve vakit giriş uyarıları',
      icon: _camiIkonAdi,
      importance: sesAcik ? Importance.high : Importance.defaultImportance,
      priority: sesAcik ? Priority.high : Priority.defaultPriority,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      playSound: sesAcik,
      sound: ozelSes ? RawResourceAndroidNotificationSound(sesId) : null,
      enableVibration: true,
      enableLights: true,
      audioAttributesUsage: AudioAttributesUsage.notification,
    );

    final iosDetay = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentBadge: true,
      presentSound: sesAcik,
      sound: ozelSes ? '$sesId.caf' : null,
      interruptionLevel: sesAcik
          ? InterruptionLevel.timeSensitive
          : InterruptionLevel.active,
      threadIdentifier: threadIdentifier ?? 'nida_namaz_alarmlari',
    );

    return NotificationDetails(
      android: androidDetay,
      iOS: iosDetay,
    );
  }

  static String _dakikaIkonAdiGetir(int kalanDakika) {
    if (kalanDakika >= 0 && kalanDakika < 60) {
      final ikiHane = kalanDakika.toString().padLeft(2, '0');
      return 'ic_cami_$ikiHane';
    }
    return _camiIkonAdi;
  }

  static Future<void> _saatDiliminiHazirla() async {
    if (_tzHazir) return;
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _tzHazir = true;
  }

  static Future<void> baslat() async {
    if (kIsWeb) return;

    await _saatDiliminiHazirla();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings(_camiIkonAdi);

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

    try {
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
          critical: false,
        );
      }
    } catch (e) {
      debugPrint('BildirimServisi.baslat hatasi: $e');
    }
  }

  static Future<void> vakitBildirimleriniZamanla({
    required Map<String, String> vakitler,
    required Map<String, bool> vakitBildirimleri,
    required bool tamVakitAktif,
    required bool yarimSaatAktif,
    required bool ozelAktif,
    required int ozelDakika,
    required bool bildirimlerAktif,
    bool? sesAktifOverride,
    String? sesIdOverride,
  }) async {
    if (kIsWeb || vakitler.isEmpty) return;

    await _saatDiliminiHazirla();

    try {
      final bekleyenler = await plugin.pendingNotificationRequests();
      for (final req in bekleyenler) {
        if (req.id != kaliciSayacBildirimId) {
          await plugin.cancel(req.id);
        }
      }
    } catch (e) {
      debugPrint('Bekleyen bildirimler temizlenemedi: $e');
    }

    if (!bildirimlerAktif) return;

    final prefs = await SharedPreferences.getInstance();
    final bool sesAcik =
        sesAktifOverride ?? (prefs.getBool('bildirimSesiAktif') ?? true);
    final String seciliSes = (sesIdOverride != null &&
            sesSecenekleri.containsKey(sesIdOverride))
        ? sesIdOverride
        : await seciliSesiGetir();

    await _androidKanaliniHazirla(sesAcik: sesAcik, sesId: seciliSes);

    final now = tz.TZDateTime.now(tz.local);
    int idSayaci = 2000;

    final detay = _bildirimDetayiOlustur(
      sesAcik: sesAcik,
      sesId: seciliSes,
    );

    for (final entry in vakitler.entries) {
      final vakitAdi = entry.key;
      if (vakitAdi == 'Güneş') continue;
      if (!(vakitBildirimleri[vakitAdi] ?? true)) continue;

      final parcalar = entry.value.split(':');
      if (parcalar.length < 2) continue;
      final saat = int.tryParse(parcalar[0].trim());
      final dakika = int.tryParse(parcalar[1].trim());
      if (saat == null || dakika == null) continue;

      var hedef = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        saat,
        dakika,
      );
      if (!hedef.isAfter(now)) {
        hedef = hedef.add(const Duration(days: 1));
      }

      final zamanlamalar = <({tz.TZDateTime zaman, String mesaj})>[
        if (tamVakitAktif)
          (
            zaman: hedef,
            mesaj: '$vakitAdi vakti girdi, Allah kabul etsin. 🕌',
          ),
        if (yarimSaatAktif)
          (
            zaman: hedef.subtract(const Duration(minutes: 30)),
            mesaj: '$vakitAdi vaktine 30 dakika kaldı. 🕌',
          ),
        if (ozelAktif && ozelDakika > 0)
          (
            zaman: hedef.subtract(Duration(minutes: ozelDakika)),
            mesaj: '$vakitAdi vaktine $ozelDakika dakika kaldı. 🕌',
          ),
      ];

      for (final item in zamanlamalar) {
        if (!item.zaman.isAfter(now)) continue;
        try {
          await plugin.zonedSchedule(
            idSayaci++,
            '$vakitAdi Vakti 🕌',
            item.mesaj,
            item.zaman,
            detay,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (e) {
          debugPrint('zonedSchedule hatasi ($vakitAdi): $e');
        }
      }
    }
  }

  static Future<void> kaliciSayacBildirimiGuncelle({
    required String sehir,
    required String sonrakiVakit,
    required String kalanSure,
    required int kalanDakika,
    int hedefEpochMs = 0,
    Map<String, String>? vakitSaatleri,
    Color? widgetRengi,
    bool bildirimlerAktif = true,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    if (!bildirimlerAktif) {
      try {
        await plugin.cancel(kaliciSayacBildirimId);
      } catch (_) {}
      return;
    }

    final int guvenliDakika = kalanDakika < 0 ? 0 : kalanDakika;
    final String aktifIkonAdi = _dakikaIkonAdiGetir(guvenliDakika);
    final int aktifRenkArgb =
        (widgetRengi ?? const Color(0xFFFBBF24)).toARGB32();

    const siraliVakitler = [
      'İmsak',
      'Güneş',
      'Öğle',
      'İkindi',
      'Akşam',
      'Yatsı',
    ];
    final vakitKalemleri = siraliVakitler.map((v) {
      final saat = vakitSaatleri?[v] ?? '--:--';
      final aktifMi = v.toLowerCase() == sonrakiVakit.toLowerCase();
      final kalanEtiket =
          kalanSure.isNotEmpty ? kalanSure : '$guvenliDakika dk';
      final sayacDegeri = aktifMi
          ? (saat == '--:--' ? kalanEtiket : '$saat • $kalanEtiket')
          : saat;
      return <String, String>{
        'ad': v,
        'sayac': sayacDegeri,
        'aktif': aktifMi ? '1' : '0',
      };
    }).toList();

    try {
      await _nativeChannel.invokeMethod('kaliciVakitBildirimiGuncelle', {
        'bildirimId': kaliciSayacBildirimId,
        'kanalId': _kaliciKanalId,
        'kanalAdi': _kaliciKanalAdi,
        'ikonAdi': aktifIkonAdi,
        'kalanDakika': guvenliDakika,
        'kalanSure': kalanSure,
        'hedefEpochMs': hedefEpochMs,
        'sehir': sehir,
        'aktifVakit': sonrakiVakit,
        'aktifRenkArgb': aktifRenkArgb,
        'vakitler': vakitKalemleri,
      });
    } catch (e) {
      debugPrint('kaliciSayacBildirimiGuncelle native hatasi: $e');
    }
  }

  static Future<void> alarmBildirimiGonder({
    required String vakitAdi,
    required String mesaj,
    required int bildirimId,
    bool bildirimlerAktif = true,
    bool? sesAktifOverride,
    String? sesIdOverride,
  }) async {
    if (kIsWeb || !bildirimlerAktif) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final bool sesAcik =
          sesAktifOverride ?? (prefs.getBool('bildirimSesiAktif') ?? true);
      final String seciliSes = (sesIdOverride != null &&
              sesSecenekleri.containsKey(sesIdOverride))
          ? sesIdOverride
          : await seciliSesiGetir();

      await _androidKanaliniHazirla(sesAcik: sesAcik, sesId: seciliSes);

      final platformChannelSpecifics = _bildirimDetayiOlustur(
        sesAcik: sesAcik,
        sesId: seciliSes,
      );

      final temizMesaj = mesaj.contains('🕌') ? mesaj : '$mesaj 🕌';

      await plugin.show(
        bildirimId,
        '$vakitAdi Vakti 🕌',
        temizMesaj,
        platformChannelSpecifics,
      );
    } catch (e) {
      debugPrint('alarmBildirimiGonder hatasi: $e');
    }
  }
}