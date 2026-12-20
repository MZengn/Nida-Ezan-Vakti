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

  static ({int saat, int dakika})? _saatDakikaAyristir(String? saatStr) {
    if (saatStr == null || saatStr.trim().isEmpty) return null;
    final parcalar = saatStr.trim().split(':');
    if (parcalar.length < 2) return null;
    final saat = int.tryParse(parcalar[0].trim());
    final dakika = int.tryParse(parcalar[1].trim());
    if (saat == null || dakika == null) return null;
    if (saat < 0 || saat > 23 || dakika < 0 || dakika > 59) return null;
    return (saat: saat, dakika: dakika);
  }

  static String saatKaydir(String saatStr, int kaydirmaDakika) {
    if (kaydirmaDakika == 0) return saatStr;
    final parsed = _saatDakikaAyristir(saatStr);
    if (parsed == null) return saatStr;

    final baz = DateTime(2026, 1, 1, parsed.saat, parsed.dakika)
        .add(Duration(minutes: kaydirmaDakika));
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
    final timings = data['data']?['timings'] as Map<String, dynamic>? ?? {};
    final hijri = data['data']?['date']?['hijri'] as Map<String, dynamic>?;

    final String hicriGun = hijri?['day']?.toString() ?? '';
    final String hicriAy = hijri?['month']?['en']?.toString() ?? '';
    final String hicriYil = hijri?['year']?.toString() ?? '';
    final String hicriTarih = (hicriGun.isNotEmpty && hicriAy.isNotEmpty)
        ? '$hicriGun ${_hicriAyTurkce(hicriAy)} $hicriYil'.trim()
        : '';

    String temizSaat(dynamic raw, String fallback) {
      final s = raw?.toString() ?? '';
      return s.length >= 5 ? s.substring(0, 5) : fallback;
    }

    final VakitHaritasi vakitler = {
      'İmsak': temizSaat(timings['Fajr'], '--:--'),
      'Güneş': temizSaat(timings['Sunrise'], '--:--'),
      'Öğle': temizSaat(timings['Dhuhr'], '--:--'),
      'İkindi': temizSaat(timings['Asr'], '--:--'),
      'Akşam': temizSaat(timings['Maghrib'], '--:--'),
      'Yatsı': temizSaat(timings['Isha'], '--:--'),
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

    String temizSaat(dynamic raw) {
      final s = raw?.toString() ?? '--:--';
      return s.length >= 5 ? s.substring(0, 5) : '--:--';
    }

    return gunler.map<AylikVakitSatiri>((item) {
      final timings = item['timings'] as Map<String, dynamic>? ?? {};
      final readable = item['date']?['readable']?.toString() ?? '';
      final dayStr = item['date']?['gregorian']?['day']?.toString() ?? '';
      final hijriDay = item['date']?['hijri']?['day']?.toString() ?? '';
      final hijriMonth = _hicriAyTurkce(
        item['date']?['hijri']?['month']?['en']?.toString() ?? '',
      );

      return {
        'gun': dayStr.isNotEmpty ? dayStr : readable,
        'hicri': '$hijriDay $hijriMonth'.trim(),
        'İmsak': saatKaydir(temizSaat(timings['Fajr']), kaydirmaDakika),
        'Güneş': saatKaydir(temizSaat(timings['Sunrise']), kaydirmaDakika),
        'Öğle': saatKaydir(temizSaat(timings['Dhuhr']), kaydirmaDakika),
        'İkindi': saatKaydir(temizSaat(timings['Asr']), kaydirmaDakika),
        'Akşam': saatKaydir(temizSaat(timings['Maghrib']), kaydirmaDakika),
        'Yatsı': saatKaydir(temizSaat(timings['Isha']), kaydirmaDakika),
      };
    }).toList();
  }

  static DetayHaritasi siradakiVakitVeSureHesapla(
    VakitHaritasi vakitListesi,
    DateTime simdi,
  ) {
    final yatsiDefault = _saatDakikaAyristir(vakitListesi['Yatsı']) ??
        (saat: 20, dakika: 0);
    final imsakDefault = _saatDakikaAyristir(vakitListesi['İmsak']) ??
        (saat: 5, dakika: 0);

    DateTime oncekiZaman = DateTime(
      simdi.year,
      simdi.month,
      simdi.day - 1,
      yatsiDefault.saat,
      yatsiDefault.dakika,
    );
    DateTime? hedefZaman;
    String sonrakiVakit = '';

    final gecerliKayitlar = <({String ad, DateTime zaman})>[];
    for (final entry in vakitListesi.entries) {
      final parsed = _saatDakikaAyristir(entry.value);
      if (parsed == null) continue;
      gecerliKayitlar.add((
        ad: entry.key,
        zaman: DateTime(
          simdi.year,
          simdi.month,
          simdi.day,
          parsed.saat,
          parsed.dakika,
        ),
      ));
    }

    for (int i = 0; i < gecerliKayitlar.length; i++) {
      final kayit = gecerliKayitlar[i];
      if (kayit.zaman.isAfter(simdi)) {
        hedefZaman = kayit.zaman;
        sonrakiVakit = kayit.ad;
        if (i > 0) {
          oncekiZaman = gecerliKayitlar[i - 1].zaman;
        } else {
          oncekiZaman = DateTime(
            simdi.year,
            simdi.month,
            simdi.day - 1,
            yatsiDefault.saat,
            yatsiDefault.dakika,
          );
        }
        break;
      }
    }

    if (hedefZaman == null) {
      oncekiZaman = DateTime(
        simdi.year,
        simdi.month,
        simdi.day,
        yatsiDefault.saat,
        yatsiDefault.dakika,
      );
      hedefZaman = DateTime(
        simdi.year,
        simdi.month,
        simdi.day + 1,
        imsakDefault.saat,
        imsakDefault.dakika,
      );
      sonrakiVakit = gecerliKayitlar.isNotEmpty ? gecerliKayitlar.first.ad : 'İmsak';
    }

    final fark = hedefZaman.difference(simdi);
    final guvenliFark = fark.isNegative ? Duration.zero : fark;
    final toplamDilimSaniye =
        math.max(1, hedefZaman.difference(oncekiZaman).inSeconds);
    final gecenSaniye =
        simdi.difference(oncekiZaman).inSeconds.clamp(0, toplamDilimSaniye);
    final ilerlemeOrani = (gecenSaniye / toplamDilimSaniye).clamp(0.0, 1.0);

    final saatStr = guvenliFark.inHours.toString().padLeft(2, '0');
    final dkStr = (guvenliFark.inMinutes % 60).toString().padLeft(2, '0');
    final snStr = (guvenliFark.inSeconds % 60).toString().padLeft(2, '0');
    final formatliSure = '$saatStr:$dkStr:$snStr';

    return {
      'sonrakiVakit': sonrakiVakit,
      'kalanSure': formatliSure,
      'kalanDakika': guvenliFark.inMinutes,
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
    const lat2 = kabeLat * math.pi / 180.0;
    const lon2 = kabeLon * math.pi / 180.0;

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

      var izin = await Geolocator.checkPermission().timeout(
          const Duration(seconds: 4),
          onTimeout: () => LocationPermission.denied);
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission().timeout(
            const Duration(seconds: 6),
            onTimeout: () => LocationPermission.denied);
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
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    final ayIndex = (tarih.month - 1).clamp(0, 11);
    return '${tarih.day} ${aylar[ayIndex]} ${tarih.year}';
  }
}