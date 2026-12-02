import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import 'package:workmanager/workmanager.dart';
import 'vakit_servisi.dart';

class WidgetServisi {
  static const String _androidWidgetName = 'EzanWidgetProvider';
  static const String arkaPlanGorevAdi = 'nidaEzanVaktiArkaPlanGorevi';

  static String aktifVaktiBul(VakitHaritasi vakitler, DateTime simdi) {
    if (vakitler.isEmpty) return '';
    final sirali = vakitler.entries.toList();
    String aktif = sirali.last.key;

    for (int i = 0; i < sirali.length; i++) {
      final parcalar = sirali[i].value.split(':');
      if (parcalar.length < 2) continue;
      final saat = int.tryParse(parcalar[0]);
      final dakika = int.tryParse(parcalar[1]);
      if (saat == null || dakika == null) continue;

      final vakitZamani = DateTime(simdi.year, simdi.month, simdi.day, saat, dakika);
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

  static String _renkToHex(Color color) {
    return '#${color.value.toRadixString(16).padLeft(8, '0').toUpperCase()}';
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
      final hesaplananAktifVakit = aktifVakit.isNotEmpty
          ? aktifVakit
          : aktifVaktiBul(tumVakitler, simdi);
      final hedefEpochMs = hedefEpochHesapla(tumVakitler, simdi);

      await HomeWidget.saveWidgetData<String>('sehir', sehir);
      await HomeWidget.saveWidgetData<String>('sonraki_vakit', sonrakiVakit);
      await HomeWidget.saveWidgetData<String>('kalan_sure', kalanSure);
      await HomeWidget.saveWidgetData<String>('aktif_vakit', hesaplananAktifVakit);
      await HomeWidget.saveWidgetData<int>('hedef_epoch_ms', hedefEpochMs);
      await HomeWidget.saveWidgetData<String>('tum_vakitler_json', jsonEncode(tumVakitler));

      if (bgColor != null) {
        await HomeWidget.saveWidgetData<String>('tema_bg_hex', _renkToHex(bgColor));
      }
      if (cardColor != null) {
        await HomeWidget.saveWidgetData<String>('tema_card_hex', _renkToHex(cardColor));
      }
      if (accentColor != null) {
        await HomeWidget.saveWidgetData<String>('tema_accent_hex', _renkToHex(accentColor));
      }
      if (textColor != null) {
        await HomeWidget.saveWidgetData<String>('tema_text_hex', _renkToHex(textColor));
      }

      await HomeWidget.updateWidget(
        androidName: _androidWidgetName,
        iOSName: 'EzanWidget',
      );
    } catch (_) {}
  }

  static Future<void> arkaPlanGoreviniBaslat() async {
    try {
      await Workmanager().initialize(_callbackDispatcher, isInDebugMode: false);
      await Workmanager().registerPeriodicTask(
        arkaPlanGorevAdi,
        arkaPlanGorevAdi,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(networkType: NetworkType.connected),
      );
    } catch (_) {}
  }
}

@pragma('vm:entry-point')
void _callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    return Future.value(true);
  });
}