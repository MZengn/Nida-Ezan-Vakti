import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import 'bildirim_servisi.dart';
import 'vakit_servisi.dart';

class WidgetServisi {
  static const String _androidWidgetName = 'EzanWidgetProvider';
  static const String _androidMiniWidgetName = 'CamiMiniWidgetProvider';
  static const String arkaPlanGorevAdi = 'nidaEzanVaktiArkaPlanGorevi';
  static bool _workmanagerBaslatildi = false;

  static String aktifVaktiBul(VakitHaritasi vakitler, DateTime simdi) {
    if (vakitler.isEmpty) return '';
    final sirali = vakitler.entries.toList();
    String aktif = sirali.last.key;

    for (int i = 0; i < sirali.length; i++) {
      final parcalar = sirali[i].value.split(':');
      if (parcalar.length < 2) continue;
      final saat = int.tryParse(parcalar[0].trim());
      final dakika = int.tryParse(parcalar[1].trim());
      if (saat == null || dakika == null) continue;

      final vakitZamani =
          DateTime(simdi.year, simdi.month, simdi.day, saat, dakika);
      if (!simdi.isBefore(vakitZamani)) {
        aktif = sirali[i].key;
      } else {
        break;
      }
    }
    return aktif;
  }

  static int hedefEpochHesapla(VakitHaritasi vakitler, DateTime simdi) {
    if (vakitler.isEmpty) return 0;
    final hesap = VakitServisi.siradakiVakitVeSureHesapla(vakitler, simdi);
    final iso = hesap['hedefZamanIso'] as String? ?? '';
    final hedef = DateTime.tryParse(iso);
    if (hedef != null) return hedef.millisecondsSinceEpoch;
    return 0;
  }

  static int kalanDakikaHesapla({
    required VakitHaritasi vakitler,
    required DateTime simdi,
    required int hedefEpochMs,
    Map<String, dynamic>? mevcutHesap,
  }) {
    if (hedefEpochMs > 0) {
      final farkMs = hedefEpochMs - simdi.millisecondsSinceEpoch;
      if (farkMs <= 0) return 0;
      return (farkMs / 60000).ceil();
    }

    if (vakitler.isEmpty) return 0;
    final hesap =
        mevcutHesap ?? VakitServisi.siradakiVakitVeSureHesapla(vakitler, simdi);
    final kalan = hesap['kalanDakika'];
    if (kalan is int && kalan >= 0) return kalan;
    return int.tryParse(kalan?.toString() ?? '0') ?? 0;
  }

  static String dakikaEtiketiOlustur(int kalanDakika) {
    final guvenliDakika = kalanDakika < 0 ? 0 : kalanDakika;
    if (guvenliDakika == 0) return '0 dk';
    if (guvenliDakika < 60) return '$guvenliDakika dk';
    final saat = guvenliDakika ~/ 60;
    final dk = guvenliDakika % 60;
    return dk == 0 ? '$saat sa' : '$saat sa $dk dk';
  }

  static String _renkToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
  }

  static Future<void> verileriYazVeGuncelle({
    required String sehir,
    required String sonrakiVakit,
    required String kalanSure,
    VakitHaritasi tumVakitler = const {},
    String aktifVakit = '',
    Color? bgColor,
    Color? cardColor,
    Color? accentColor,
    Color? textColor,
  }) async {
    try {
      final simdi = DateTime.now();
      final hesap = tumVakitler.isNotEmpty
          ? VakitServisi.siradakiVakitVeSureHesapla(tumVakitler, simdi)
          : const <String, dynamic>{};

      final tazeSonrakiVakit =
          (hesap['sonrakiVakit'] as String?)?.isNotEmpty == true
              ? hesap['sonrakiVakit'] as String
              : sonrakiVakit;
      final tazeKalanSure = (hesap['kalanSure'] as String?)?.isNotEmpty == true
          ? hesap['kalanSure'] as String
          : kalanSure;
      final hesaplananAktifVakit = aktifVakit.isNotEmpty
          ? aktifVakit
          : aktifVaktiBul(tumVakitler, simdi);

      final iso = hesap['hedefZamanIso'] as String? ?? '';
      final parsedHedef = DateTime.tryParse(iso);
      final hedefEpochMs = parsedHedef != null
          ? parsedHedef.millisecondsSinceEpoch
          : hedefEpochHesapla(tumVakitler, simdi);

      final kalanDakika = kalanDakikaHesapla(
        vakitler: tumVakitler,
        simdi: simdi,
        hedefEpochMs: hedefEpochMs,
        mevcutHesap: hesap,
      );
      final son60DkAktif = kalanDakika <= 60;
      final dakikaEtiketi = dakikaEtiketiOlustur(kalanDakika);

      await HomeWidget.saveWidgetData<String>('sehir', sehir);
      await HomeWidget.saveWidgetData<String>('sonraki_vakit', tazeSonrakiVakit);
      await HomeWidget.saveWidgetData<String>('kalan_sure', tazeKalanSure);
      await HomeWidget.saveWidgetData<int>('kalan_dakika', kalanDakika);
      await HomeWidget.saveWidgetData<String>('kalan_dakika_etiketi', dakikaEtiketi);
      await HomeWidget.saveWidgetData<bool>('son_60_dk_aktif', son60DkAktif);
      await HomeWidget.saveWidgetData<String>('aktif_vakit', hesaplananAktifVakit);
      await HomeWidget.saveWidgetData<int>('hedef_epoch_ms', hedefEpochMs);
      await HomeWidget.saveWidgetData<String>(
          'tum_vakitler_json', jsonEncode(tumVakitler));

      if (bgColor != null) {
        await HomeWidget.saveWidgetData<String>('tema_bg_hex', _renkToHex(bgColor));
      }
      if (cardColor != null) {
        await HomeWidget.saveWidgetData<String>(
            'tema_card_hex', _renkToHex(cardColor));
      }
      if (accentColor != null) {
        await HomeWidget.saveWidgetData<String>(
            'tema_accent_hex', _renkToHex(accentColor));
      }
      if (textColor != null) {
        await HomeWidget.saveWidgetData<String>(
            'tema_text_hex', _renkToHex(textColor));
      }

      await HomeWidget.updateWidget(
        androidName: _androidWidgetName,
        iOSName: 'EzanWidget',
      );
      await HomeWidget.updateWidget(
        androidName: _androidMiniWidgetName,
      );
    } catch (_) {}
  }

  static Future<void> arkaPlanGoreviniBaslat() async {
    try {
      if (!_workmanagerBaslatildi) {
        await Workmanager().initialize(_callbackDispatcher);
        _workmanagerBaslatildi = true;
      }
      await Workmanager().registerPeriodicTask(
        arkaPlanGorevAdi,
        arkaPlanGorevAdi,
        frequency: const Duration(minutes: 15),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        constraints: Constraints(networkType: NetworkType.notRequired),
      );
    } catch (_) {}
  }

  static Future _aktifGunVakitleriniGetir(
    SharedPreferences prefs,
    String sehir,
    DateTime simdi,
  ) async {
    try {
      final raw = prefs.getString('cokGunlukVakitlerCacheV1');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final sehirMap = decoded[sehir];
          if (sehirMap is Map) {
            final tarihKey =
                '${simdi.year}-${simdi.month.toString().padLeft(2, '0')}-${simdi.day.toString().padLeft(2, '0')}';
            final gunMap = sehirMap[tarihKey];
            if (gunMap is Map && gunMap['vakitler'] is Map) {
              final vMap = gunMap['vakitler'] as Map;
              final out = <String, String>{
                for (final e in vMap.entries) e.key.toString(): e.value.toString(),
              };
              if (out.isNotEmpty) return out;
            }
          }
        }
      }
    } catch (_) {}

    final kayitliVakitlerStr = prefs.getString('vakitlerJson');
    if (kayitliVakitlerStr == null || kayitliVakitlerStr.isEmpty) {
      return const <String, String>{};
    }

    final decoded = jsonDecode(kayitliVakitlerStr);
    if (decoded is! Map) return const <String, String>{};
    return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  static Future<void> arkaPlandaDurumuTazele() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sehir = prefs.getString('secilenSehir') ?? 'Elazığ';
      final simdi = DateTime.now();

      final hamMap = await _aktifGunVakitleriniGetir(prefs, sehir, simdi);
      if (hamMap.isEmpty) return;

      final kaydirma = (prefs.getInt('vakitKaydirmaDakika') ?? 0).clamp(-5, 15);
      final aktifVakitler =
          VakitServisi.vakitHaritasinaKaydirmaUygula(hamMap, kaydirma);
      if (aktifVakitler.isEmpty) return;

      final bildirimlerAktif = prefs.getBool('bildirimlerAktif') ?? true;
      final hesap = VakitServisi.siradakiVakitVeSureHesapla(aktifVakitler, simdi);
      final sonrakiVakit = (hesap['sonrakiVakit'] as String?) ?? 'İmsak';
      final kalanSure = (hesap['kalanSure'] as String?) ?? '00:00:00';
      final kalanDakika = (hesap['kalanDakika'] as int?) ?? 0;
      final hedefIso = (hesap['hedefZamanIso'] as String?) ?? '';
      final hedefEpochMs =
          DateTime.tryParse(hedefIso)?.millisecondsSinceEpoch ?? 0;

      await BildirimServisi.baslat();
      await BildirimServisi.kaliciSayacBildirimiGuncelle(
        sehir: sehir,
        sonrakiVakit: sonrakiVakit,
        kalanSure: kalanSure,
        kalanDakika: kalanDakika,
        hedefEpochMs: hedefEpochMs,
        vakitSaatleri: aktifVakitler,
        bildirimlerAktif: bildirimlerAktif,
      );

      await verileriYazVeGuncelle(
        sehir: sehir,
        sonrakiVakit: sonrakiVakit,
        kalanSure: kalanSure,
        tumVakitler: aktifVakitler,
        aktifVakit: aktifVaktiBul(aktifVakitler, simdi),
      );
    } catch (_) {}
  }
}

@pragma('vm:entry-point')
void _callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    await WidgetServisi.arkaPlandaDurumuTazele();
    return true;
  });
}
