import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../modeller/dini_gun.dart';
import '../veriler/uygulama_verileri.dart';

typedef VakitHaritasi = Map<String, String>;
typedef VakitGelecegi = Future<VakitHaritasi>;
typedef AylikVakitSatiri = Map<String, String>;
typedef AylikVakitListesi = List<AylikVakitSatiri>;
typedef DetayHaritasi = Map<String, dynamic>;
typedef DetayGelecegi = Future<DetayHaritasi>;
typedef AylikGelecegi = Future<AylikVakitListesi>;
typedef SehirSonucuGelecegi = Future<String?>;

class VakitServisi {
  static const SehirListesi besVakitListesi = [
    'İmsak',
    'Öğle',
    'İkindi',
    'Akşam',
    'Yatsı',
  ];

  static String saatKaydir(String saatStr, int kaydirmaDakika) {
    if (kaydirmaDakika == 0) return saatStr;
    final parcalar = saatStr.split(':');
    if (parcalar.length < 2) return saatStr;
    final saat = int.tryParse(parcalar[0]);
    final dakika = int.tryParse(parcalar[1]);
    if (saat == null || dakika == null) return saatStr;

    final baz = DateTime(2026, 1, 1, saat, dakika).add(Duration(minutes: kaydirmaDakika));
    return '${baz.hour.toString().padLeft(2, '0')}:${baz.minute.toString().padLeft(2, '0')}';
  }

  static VakitHaritasi vakitHaritasinaKaydirmaUygula(
    VakitHaritasi hamVakitler,
    int kaydirmaDakika,
  ) {
    return hamVakitler.map(
      (key, value) => MapEntry(key, saatKaydir(value, kaydirmaDakika)),
    );
  }

  static DetayGelecegi bugunDetayVerisiniGetir(String sehir) async {
    final encodedSehir = Uri.encodeComponent(sehir);
    final url = Uri.parse(
      'https://api.aladhan.com/v1/timingsByCity?city=$encodedSehir&country=Turkey&method=13&zone=Europe/Istanbul',
    );

    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Vakit verisi alınamadı (${response.statusCode})');
    }

    final data = jsonDecode(response.body);
    final timings = data['data']['timings'];
    final hijri = data['data']['date']?['hijri'];

    final String hicriGun = hijri?['day']?.toString() ?? '';
    final String hicriAy = hijri?['month']?['en']?.toString() ?? '';
    final String hicriYil = hijri?['year']?.toString() ?? '';
    final String hicriTarih = (hicriGun.isNotEmpty && hicriAy.isNotEmpty)
        ? '$hicriGun ${_hicriAyTurkce(hicriAy)}$hicriYil'
        : '';

    final VakitHaritasi vakitler = {
      'İmsak': timings['Fajr'].toString().substring(0, 5),
      'Güneş': timings['Sunrise'].toString().substring(0, 5),
      'Öğle': timings['Dhuhr'].toString().substring(0, 5),
      'İkindi': timings['Asr'].toString().substring(0, 5),
      'Akşam': timings['Maghrib'].toString().substring(0, 5),
      'Yatsı': timings['Isha'].toString().substring(0, 5),
    };

    return {
      'vakitler': vakitler,
      'hicriTarih': hicriTarih,
    };
  }

  static String _hicriAyTurkce(String ingilizceAy) {
    switch (ingilizceAy) {
      case 'Muharram':
        return 'Muharrem';
      case 'Safar':
        return 'Safer';
      case "Rabi' al-awwal":
      case 'Rabi al-awwal':
        return 'Rebiülevvel';
      case "Rabi' al-thani":
      case 'Rabi al-thani':
        return 'Rebiülahir';
      case 'Jumada al-awwal':
        return 'Cemaziyelevvel';
      case 'Jumada al-thani':
        return 'Cemaziyelahir';
      case 'Rajab':
        return 'Recep';
      case "Sha'ban":
      case 'Shaban':
        return 'Şaban';
      case 'Ramadan':
        return 'Ramazan';
      case 'Shawwal':
        return 'Şevval';
      case "Dhu al-Qi'dah":
      case 'Dhu al-Qidah':
        return 'Zilkade';
      case 'Dhu al-Hijjah':
        return 'Zilhicce';
      default:
        return ingilizceAy;
    }
  }

  static AylikGelecegi aylikVakitleriGetir({
    required String sehir,
    required int yil,
    required int ay,
    int kaydirmaDakika = 0,
  }) async {
    final encodedSehir = Uri.encodeComponent(sehir);
    final url = Uri.parse(
      'https://api.aladhan.com/v1/calendarByCity/$yil/$ay?city=$encodedSehir&country=Turkey&method=13',
    );

    final response = await http.get(url);
    if (response.statusCode != 200) {
      throw Exception('Aylık vakitler alınamadı (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    final List<dynamic> gunler = decoded['data'] as List<dynamic>;

    return gunler.map<AylikVakitSatiri>((item) {
      final timings = item['timings'] as Map<String, dynamic>;
      final readable = item['date']?['readable']?.toString() ?? '';
      final dayStr = item['date']?['gregorian']?['day']?.toString() ?? '';
      final hijriDay = item['date']?['hijri']?['day']?.toString() ?? '';
      final hijriMonth = _hicriAyTurkce(
        item['date']?['hijri']?['month']?['en']?.toString() ?? '',
      );

      return {
        'gun': dayStr.isNotEmpty ? dayStr : readable,
        'hicri': '$hijriDay$hijriMonth'.trim(),
        'İmsak': saatKaydir(timings['Fajr'].toString().substring(0, 5), kaydirmaDakika),
        'Güneş': saatKaydir(timings['Sunrise'].toString().substring(0, 5), kaydirmaDakika),
        'Öğle': saatKaydir(timings['Dhuhr'].toString().substring(0, 5), kaydirmaDakika),
        'İkindi': saatKaydir(timings['Asr'].toString().substring(0, 5), kaydirmaDakika),
        'Akşam': saatKaydir(timings['Maghrib'].toString().substring(0, 5), kaydirmaDakika),
        'Yatsı': saatKaydir(timings['Isha'].toString().substring(0, 5), kaydirmaDakika),
      };
    }).toList();
  }

  static DetayHaritasi siradakiVakitVeSureHesapla(
    VakitHaritasi vakitListesi,
    DateTime simdi,
  ) {
    final yatsiIlkParts = (vakitListesi['Yatsı'] ?? '20:00').split(':');
    DateTime oncekiZaman = DateTime(
      simdi.year,
      simdi.month,
      simdi.day - 1,
      int.parse(yatsiIlkParts[0]),
      int.parse(yatsiIlkParts[1]),
    );
    DateTime? hedefZaman;
    String sonrakiVakit = '';

    final entries = vakitListesi.entries.toList();
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final saatParcalari = entry.value.split(':');
      final vakitZamani = DateTime(
        simdi.year,
        simdi.month,
        simdi.day,
        int.parse(saatParcalari[0]),
        int.parse(saatParcalari[1]),
      );

      if (vakitZamani.isAfter(simdi)) {
        hedefZaman = vakitZamani;
        sonrakiVakit = entry.key;
        if (i > 0) {
          final prevParts = entries[i - 1].value.split(':');
          oncekiZaman = DateTime(
            simdi.year,
            simdi.month,
            simdi.day,
            int.parse(prevParts[0]),
            int.parse(prevParts[1]),
          );
        } else {
          final yatsiParts = (vakitListesi['Yatsı'] ?? '20:00').split(':');
          oncekiZaman = DateTime(
            simdi.year,
            simdi.month,
            simdi.day - 1,
            int.parse(yatsiParts[0]),
            int.parse(yatsiParts[1]),
          );
        }
        break;
      }
    }

    if (hedefZaman == null) {
      final yatsiParts = (vakitListesi['Yatsı'] ?? '20:00').split(':');
      oncekiZaman = DateTime(
        simdi.year,
        simdi.month,
        simdi.day,
        int.parse(yatsiParts[0]),
        int.parse(yatsiParts[1]),
      );
      final imsakParcalari = (vakitListesi['İmsak'] ?? '05:00').split(':');
      hedefZaman = DateTime(
        simdi.year,
        simdi.month,
        simdi.day + 1,
        int.parse(imsakParcalari[0]),
        int.parse(imsakParcalari[1]),
      );
      sonrakiVakit = 'İmsak';
    }

    final fark = hedefZaman.difference(simdi);
    final toplamDilimSaniye = math.max(1, hedefZaman.difference(oncekiZaman).inSeconds);
    final gecenSaniye = simdi.difference(oncekiZaman).inSeconds.clamp(0, toplamDilimSaniye);
    final ilerlemeOrani = (gecenSaniye / toplamDilimSaniye).clamp(0.0, 1.0);

    final saatStr = fark.inHours.toString().padLeft(2, '0');
    final dkStr = (fark.inMinutes % 60).toString().padLeft(2, '0');
    final snStr = (fark.inSeconds % 60).toString().padLeft(2, '0');
    final formatliSure = '$saatStr:$dkStr:$snStr';

    return {
      'sonrakiVakit': sonrakiVakit,
      'kalanSure': formatliSure,
      'kalanDakika': fark.inMinutes,
      'hedefZamanIso': hedefZaman.toIso8601String(),
      'ilerlemeOrani': ilerlemeOrani,
    };
  }

  static double kibleAcisiHesapla(String sehir) {
    final coords = turkiyeSehirKoordinatlari[sehir] ?? [38.6810, 39.2264];
    const double kabeLat = 21.4225;
    const double kabeLon = 39.8262;

    final lat1 = coords[0] * math.pi / 180.0;
    final lon1 = coords[1] * math.pi / 180.0;
    final lat2 = kabeLat * math.pi / 180.0;
    final lon2 = kabeLon * math.pi / 180.0;

    final dLon = lon2 - lon1;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
  }

  static String enYakinSehirBul(double lat, double lon) {
    String enYakinSehir = 'Elazığ';
    double enKisaMesafe = double.infinity;

    for (final entry in turkiyeSehirKoordinatlari.entries) {
      final sLat = entry.value[0];
      final sLon = entry.value[1];
      final dLat = (sLat - lat) * 111.0;
      final dLon = (sLon - lon) * 111.0 * math.cos(lat * math.pi / 180.0);
      final mesafe = math.sqrt(dLat * dLat + dLon * dLon);
      if (mesafe < enKisaMesafe) {
        enKisaMesafe = mesafe;
        enYakinSehir = entry.key;
      }
    }
    return enYakinSehir;
  }

  static SehirSonucuGelecegi cihazKonumundanSehirBul() async {
    if (kIsWeb) return null;

    try {
      final servisAcik = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 4), onTimeout: () => false);
      if (!servisAcik) return null;

      var izin = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 4), onTimeout: () => LocationPermission.denied);
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 6), onTimeout: () => LocationPermission.denied);
      }

      if (izin == LocationPermission.denied ||
          izin == LocationPermission.deniedForever) {
        return null;
      }

      final pozisyon = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 6),
      );

      return enYakinSehirBul(pozisyon.latitude, pozisyon.longitude);
    } catch (_) {
      return null;
    }
  }

  static DiniGun? siradakiDiniGun(DiniGunListesi gunler) {
    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);

    final sirali = [...gunler]..sort((a, b) => a.tarih.compareTo(b.tarih));

    for (final gun in sirali) {
      final hedefGun = DateTime(gun.tarih.year, gun.tarih.month, gun.tarih.day);
      if (!hedefGun.isBefore(bugun)) {
        return gun;
      }
    }
    return null;
  }

  static String tarihFormatla(DateTime tarih) {
    const aylar = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    return '${tarih.day} ${aylar[tarih.month - 1]}${tarih.year}';
  }
}