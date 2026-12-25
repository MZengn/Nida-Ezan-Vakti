import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ayarlar_sayfasi.dart';
import 'ekranlar/acilis_ekrani.dart';
import 'ekranlar/kible_pusulasi_sheet.dart';
import 'ekranlar/sehir_secim_ekrani.dart';
import 'servisler/bildirim_servisi.dart';
import 'servisler/ios_bildirim_servisi.dart';
import 'servisler/vakit_servisi.dart';
import 'servisler/widget_servisi.dart';
import 'veriler/uygulama_verileri.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AcilisGecisUygulamasi());
  unawaited(_bildirimAltyapisiniBaslat());
  unawaited(WidgetServisi.arkaPlanGoreviniBaslat());
}

Future<void> _bildirimAltyapisiniBaslat() async {
  await BildirimServisi.baslat();
  if (!kIsWeb && Platform.isIOS) {
    await IosBildirimServisi.baslat(BildirimServisi.plugin);
  }
}

class AcilisGecisUygulamasi extends StatefulWidget {
  const AcilisGecisUygulamasi({super.key});

  @override
  State<AcilisGecisUygulamasi> createState() => _AcilisGecisUygulamasiState();
}

class _AcilisGecisUygulamasiState extends State<AcilisGecisUygulamasi> {
  int _asama = 0;
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _ilkDurumuKontrolEt();
  }

  Future<void> _ilkDurumuKontrolEt() async {
    final prefs = await SharedPreferences.getInstance();
    final secildiMi = prefs.getBool('ilkAcilisSehirSecildi') ?? false;
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;
    setState(() {
      _asama = secildiMi ? 2 : 1;
      _yukleniyor = false;
    });
  }

  Future<void> _sehirTamamlandi(String sehir) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('secilenSehir', sehir);
    await prefs.setBool('ilkAcilisSehirSecildi', true);
    if (!mounted) return;
    setState(() => _asama = 2);
  }

  @override
  Widget build(BuildContext context) {
    if (_asama == 2) {
      return const AnaAppYoneticisi();
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      color: const Color(0xFF090D16),
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090D16),
        useMaterial3: true,
      ),
      home: _yukleniyor || _asama == 0
          ? CamiSuslemeliAcilisEkrani(
              onTamamlandi: () async {
                final prefs = await SharedPreferences.getInstance();
                final secildiMi = prefs.getBool('ilkAcilisSehirSecildi') ?? false;
                if (!mounted) return;
                setState(() {
                  _asama = secildiMi ? 2 : 1;
                  _yukleniyor = false;
                });
              },
            )
          : IlkAcilisSehirEkrani(onSehirSecildi: _sehirTamamlandi),
    );
  }
}

class AnaAppYoneticisi extends StatefulWidget {
  const AnaAppYoneticisi({super.key});

  @override
  State<AnaAppYoneticisi> createState() => _AnaAppYoneticisiState();
}

class _AnaAppYoneticisiState extends State<AnaAppYoneticisi> {
  int temaIndex = 0;

  @override
  void initState() {
    super.initState();
    _temaYukle();
  }

  Future<void> _temaYukle() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => temaIndex = prefs.getInt('temaIndex') ?? 0);
  }

  Future<void> temaDegistir(int yeniTema) async {
    final gecerliTema = (yeniTema >= 0 && yeniTema < uygulamaTemalari.length)
        ? yeniTema
        : 0;
    setState(() => temaIndex = gecerliTema);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('temaIndex', gecerliTema);
  }

  @override
  Widget build(BuildContext context) {
    final aktifTema = temaBilgisiGetir(temaIndex);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nida: Ezan Vakti',
      color: aktifTema.bg,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: aktifTema.primary,
          brightness: aktifTema.brightness,
        ),
        scaffoldBackgroundColor: aktifTema.bg,
        useMaterial3: true,
      ),
      home: AnaSayfa(
        temaIndex: temaIndex,
        renkler: temaHaritasiOlustur(temaIndex),
        onTemaDegis: temaDegistir,
      ),
    );
  }
}

class AnaSayfa extends StatefulWidget {
  final int temaIndex;
  final Map<String, dynamic> renkler;
  final Function(int) onTemaDegis;

  const AnaSayfa({
    super.key,
    required this.temaIndex,
    required this.renkler,
    required this.onTemaDegis,
  });

  @override
  State<AnaSayfa> createState() => _AnaSayfaState();
}

class _AnaSayfaState extends State<AnaSayfa> with WidgetsBindingObserver {
  static const int maxEkSehirSayisi = 2;

  Color get _bgColor => (widget.renkler['bg'] as Color?) ?? const Color(0xFF0F172A);
  Color get _cardColor => (widget.renkler['card'] as Color?) ?? const Color(0xFF1E293B);
  Color get _primaryColor => (widget.renkler['primary'] as Color?) ?? Colors.amber;
  Color get _accentColor => (widget.renkler['accent'] as Color?) ?? Colors.amber;
  Color get _textColor => (widget.renkler['text'] as Color?) ?? Colors.white;
  RenkListesi get _bannerGradient =>
      (widget.renkler['gradient'] as RenkListesi?) ??
      const [Color(0xFF1E40AF), Color(0xFF3B82F6)];

  bool _diniGunHatirlaticiGonderildi = false;
  int _sonBildirimDakikasi = -1;
  String _sonBildirimVakti = '';

  bool bildirimlerAktif = true;
  bool bildirimSesiAktif = true;
  bool gununAyetiAktif = true;
  bool vakitBarAktif = true;
  bool hicriAktif = true;
  bool diniGunHatirlaticiAktif = true;
  int vakitKaydirmaDakika = 0;

  bool tamVakitBildirimiAktif = true;
  bool yarimSaatBildirimiAktif = false;
  bool ozelBildirimAktif = false;
  int ozelBildirimDakika = 10;

  Map<String, bool> vakitBildirimleri = {
    'İmsak': true,
    'Öğle': true,
    'İkindi': true,
    'Akşam': true,
    'Yatsı': true,
  };

  Map<String, bool> gunlukKilinanVakitler = {
    'İmsak': false,
    'Öğle': false,
    'İkindi': false,
    'Akşam': false,
    'Yatsı': false,
  };
  int kazaNamaziSayisi = 0;
  String _sonTakipGunAnahtari = '';

  int zikirSayisi = 0;
  int zikirHedefi = 33;
  String seciliZikirMetni = 'Sübhanallah';

  SehirListesi ekSehirler = [];
  VakitHaritasi _hamVakitler = {};
  VakitHaritasi vakitler = {};
  String hicriTarihStr = '';
  bool yukleniyor = true;
  String hataMesaji = '';
  String secilenSehir = 'Elazığ';

  String sonrakiVakitAdi = '';
  String kalanSureStr = '00:00:00';
  double ilerlemeOrani = 0.0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sonTakipGunAnahtari = _bugunAnahtari();
    _yerelVeriyiYukle();
  }

  @override
  void didUpdateWidget(covariant AnaSayfa oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.temaIndex != widget.temaIndex && vakitler.isNotEmpty) {
      _sonBildirimDakikasi = -1;
      _sonBildirimVakti = '';
      unawaited(_widgetSenkronizeEt(sonrakiVakitAdi, kalanSureStr));
      unawaited(_sayacGuncelle());
    }
  }

  Future<void> _widgetSenkronizeEt(String sonrakiVakit, String kalanSure) async {
    if (vakitler.isEmpty) return;
    final simdi = DateTime.now();
    await WidgetServisi.verileriYazVeGuncelle(
      sehir: secilenSehir,
      sonrakiVakit: sonrakiVakit.isEmpty ? 'İmsak' : sonrakiVakit,
      kalanSure: kalanSure,
      tumVakitler: vakitler,
      aktifVakit: WidgetServisi.aktifVaktiBul(vakitler, simdi),
      bgColor: _bgColor,
      cardColor: _cardColor,
      accentColor: _accentColor,
      textColor: _textColor,
    );
  }

  Future<void> _vakitBildirimleriniSenkronizeEt({String? sesIdOverride}) async {
    if (vakitler.isEmpty) return;
    await BildirimServisi.vakitBildirimleriniZamanla(
      vakitler: vakitler,
      vakitBildirimleri: vakitBildirimleri,
      tamVakitAktif: tamVakitBildirimiAktif,
      yarimSaatAktif: yarimSaatBildirimiAktif,
      ozelAktif: ozelBildirimAktif,
      ozelDakika: ozelBildirimDakika,
      bildirimlerAktif: bildirimlerAktif,
      sesAktifOverride: bildirimSesiAktif,
      sesIdOverride: sesIdOverride,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_gunDegisiminiKontrolEt());
      if (vakitler.isNotEmpty) {
        _sayaciBaslat();
        unawaited(_vakitBildirimleriniSenkronizeEt());
      }
      _vakitleriCek();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      if (vakitler.isNotEmpty) {
        final hesap = VakitServisi.siradakiVakitVeSureHesapla(vakitler, DateTime.now());
        unawaited(
          _widgetSenkronizeEt(
            (hesap['sonrakiVakit'] as String?) ?? 'İmsak',
            (hesap['kalanSure'] as String?) ?? '00:00:00',
          ),
        );
      }
    }
  }

  String _bugunAnahtari() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _gunSonuTikleriSifirla() async {
    final sifirHarita = <String, bool>{
      for (final v in VakitServisi.besVakitListesi) v: false,
    };
    _sonTakipGunAnahtari = _bugunAnahtari();
    if (mounted) {
      setState(() {
        gunlukKilinanVakitler = sifirHarita;
      });
    } else {
      gunlukKilinanVakitler = sifirHarita;
    }
    await _namazTakipKaydet();
  }

  Future<void> _gunDegisiminiKontrolEt() async {
    final bugunKey = _bugunAnahtari();
    if (_sonTakipGunAnahtari.isNotEmpty && _sonTakipGunAnahtari != bugunKey) {
      await _gunSonuTikleriSifirla();
    }
  }

  ({VakitHaritasi vakitler, String hicriTarih})? _yerelCacheVakitleriniOku(
    SharedPreferences prefs,
    String sehir,
    DateTime simdi,
  ) {
    try {
      final raw = prefs.getString('cokGunlukVakitlerCacheV1');
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final sehirMap = decoded[sehir];
      if (sehirMap is! Map) return null;
      final tarihKey = _bugunAnahtari();
      final gunMap = sehirMap[tarihKey];
      if (gunMap is! Map) return null;
      final vRaw = gunMap['vakitler'];
      if (vRaw is! Map) return null;
      final out = <String, String>{
        for (final entry in vRaw.entries) entry.key.toString(): entry.value.toString(),
      };
      if (out.isEmpty) return null;
      final hicri = (gunMap['hicriTarih'] ?? gunMap['hicri'] ?? '').toString();
      return (vakitler: out, hicriTarih: hicri);
    } catch (_) {
      return null;
    }
  }

  Future<void> _yerelVeriyiYukle() async {
    final prefs = await SharedPreferences.getInstance();
    secilenSehir = prefs.getString('secilenSehir') ?? secilenSehir;
    bildirimlerAktif = prefs.getBool('bildirimlerAktif') ?? bildirimlerAktif;
    bildirimSesiAktif = prefs.getBool('bildirimSesiAktif') ?? bildirimSesiAktif;
    gununAyetiAktif = prefs.getBool('gununAyetiAktif') ?? gununAyetiAktif;
    vakitBarAktif = prefs.getBool('vakitBarAktif') ?? vakitBarAktif;
    hicriAktif = prefs.getBool('hicriAktif') ?? hicriAktif;
    diniGunHatirlaticiAktif =
        prefs.getBool('diniGunHatirlaticiAktif') ?? diniGunHatirlaticiAktif;
    vakitKaydirmaDakika =
        (prefs.getInt('vakitKaydirmaDakika') ?? vakitKaydirmaDakika).clamp(-5, 15);

    tamVakitBildirimiAktif =
        prefs.getBool('tamVakitBildirimiAktif') ?? tamVakitBildirimiAktif;
    yarimSaatBildirimiAktif =
        prefs.getBool('yarimSaatBildirimiAktif') ?? yarimSaatBildirimiAktif;
    ozelBildirimAktif = prefs.getBool('ozelBildirimAktif') ?? ozelBildirimAktif;
    ozelBildirimDakika = prefs.getInt('ozelBildirimDakika') ?? ozelBildirimDakika;
    hicriTarihStr = prefs.getString('hicriTarihStr') ?? '';

    zikirSayisi = prefs.getInt('zikirSayisi') ?? 0;
    zikirHedefi = prefs.getInt('zikirHedefi') ?? 33;
    seciliZikirMetni = prefs.getString('seciliZikirMetni') ?? 'Sübhanallah';
    kazaNamaziSayisi = prefs.getInt('kazaNamaziSayisi') ?? 0;

    final kayitliEkSehirler = prefs.getStringList('ekSehirler');
    if (kayitliEkSehirler != null) {
      ekSehirler = kayitliEkSehirler
          .where((s) => s != secilenSehir && turkiyeSehirKoordinatlatlariCheck(s))
          .take(maxEkSehirSayisi)
          .toList();
    }

    for (final v in VakitServisi.besVakitListesi) {
      final b = prefs.getBool('vakitBildirim_$v');
      if (b != null) vakitBildirimleri[v] = b;
    }

    final bugunKey = _bugunAnahtari();
    _sonTakipGunAnahtari = bugunKey;
    if (prefs.getString('namazTakipTarih') == bugunKey) {
      final jsonStr = prefs.getString('namazTakipJson');
      if (jsonStr != null) {
        try {
          final decoded = jsonDecode(jsonStr);
          if (decoded is Map<String, dynamic>) {
            for (final v in VakitServisi.besVakitListesi) {
              gunlukKilinanVakitler[v] = decoded[v] == true;
            }
          }
        } catch (_) {}
      }
    } else {
      await _gunSonuTikleriSifirla();
    }

    final yerelKayit = _yerelCacheVakitleriniOku(prefs, secilenSehir, DateTime.now());
    if (yerelKayit != null) {
      final hamMap = yerelKayit.vakitler;
      final yerelHicri = yerelKayit.hicriTarih;
      if (hamMap.isNotEmpty && mounted) {
        setState(() {
          _hamVakitler = hamMap;
          vakitler = VakitServisi.vakitHaritasinaKaydirmaUygula(
            hamMap,
            vakitKaydirmaDakika,
          );
          if (yerelHicri.isNotEmpty) hicriTarihStr = yerelHicri;
          yukleniyor = false;
        });
        _sayaciBaslat();
        unawaited(_vakitBildirimleriniSenkronizeEt());
      }
    } else {
      final kayitliVakitler = prefs.getString('vakitlerJson');
      if (kayitliVakitler != null) {
        try {
          final decoded = jsonDecode(kayitliVakitler);
          if (decoded is Map<String, dynamic>) {
            final hamMap = decoded.map((key, value) => MapEntry(key, value.toString()));
            if (mounted) {
              setState(() {
                _hamVakitler = hamMap;
                vakitler = VakitServisi.vakitHaritasinaKaydirmaUygula(
                  hamMap,
                  vakitKaydirmaDakika,
                );
                yukleniyor = false;
              });
            }
            _sayaciBaslat();
            unawaited(_vakitBildirimleriniSenkronizeEt());
          }
        } catch (_) {}
      }
    }

    _diniGunHatirlaticiKontrolEt();
    _vakitleriCek();
  }

  static bool turkiyeSehirKoordinatlatlariCheck(String s) =>
      turkiyeSehirKoordinatlari.containsKey(s);

  Future<void> _ekSehirleriKaydet(SehirListesi yeniListe) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('ekSehirler', yeniListe);
  }

  Future<void> _ekSehirEkleDialogAc(BuildContext context) async {
    final SehirListesi adayIller = turkiyeSehirKoordinatlari.keys
        .where((il) => il != secilenSehir && !ekSehirler.contains(il))
        .toList()
      ..sort();
    SehirListesi filtrelenmis = List<String>.from(adayIller);
    String? degistirilecekEskiSehir =
        ekSehirler.length >= maxEkSehirSayisi && ekSehirler.isNotEmpty
            ? ekSehirler.last
            : null;

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final listeDoluMu = ekSehirler.length >= maxEkSehirSayisi;
            return AlertDialog(
              backgroundColor: _cardColor,
              title: Text(
                listeDoluMu
                    ? 'Ek Şehir Değiştir (${ekSehirler.length}/$maxEkSehirSayisi)'
                    : 'Ek Şehir Ekle (${ekSehirler.length}/$maxEkSehirSayisi)',
                style: TextStyle(color: _textColor, fontSize: 16),
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 390,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (listeDoluMu && ekSehirler.isNotEmpty) ...[
                      Text(
                        'Hangisinin yerine eklensin?',
                        style: TextStyle(
                          color: _textColor.withValues(alpha: 0.75),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: ekSehirler.map((eskiIl) {
                          final seciliHedef = degistirilecekEskiSehir == eskiIl;
                          return ChoiceChip(
                            label: Text(eskiIl),
                            selected: seciliHedef,
                            selectedColor: _accentColor,
                            backgroundColor: _bgColor,
                            labelStyle: TextStyle(
                              color: seciliHedef ? Colors.black : _textColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) {
                              setDialogState(() {
                                degistirilecekEskiSehir = eskiIl;
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextField(
                      style: TextStyle(color: _textColor),
                      decoration: InputDecoration(
                        hintText: 'Gideceğin ili ara...',
                        hintStyle: TextStyle(color: _textColor.withValues(alpha: 0.5)),
                        prefixIcon: Icon(Icons.search, color: _accentColor),
                        filled: true,
                        fillColor: _bgColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) {
                        final q = turkceAramaNormalize(val);
                        setDialogState(() {
                          filtrelenmis = adayIller
                              .where((il) => turkceAramaNormalize(il).contains(q))
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtrelenmis.length,
                        itemBuilder: (_, i) {
                          final il = filtrelenmis[i];
                          return ListTile(
                            dense: true,
                            title: Text(il, style: TextStyle(color: _textColor)),
                            onTap: () async {
                              final List<String> guncelEk = List<String>.from(ekSehirler);
                              if (listeDoluMu && degistirilecekEskiSehir != null) {
                                final idx = guncelEk.indexOf(degistirilecekEskiSehir!);
                                if (idx != -1) {
                                  guncelEk[idx] = il;
                                } else {
                                  guncelEk[guncelEk.length - 1] = il;
                                }
                              } else {
                                guncelEk.add(il);
                              }
                              final sinirliEk = guncelEk.take(maxEkSehirSayisi).toList();
                              setState(() => ekSehirler = sinirliEk);
                              await _ekSehirleriKaydet(sinirliEk);
                              if (context.mounted) Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _ekSehriKaldir(String il) async {
    final guncelEk = ekSehirler.where((s) => s != il).toList();
    setState(() => ekSehirler = guncelEk);
    await _ekSehirleriKaydet(guncelEk);
  }

  Future<void> _sehreGecisYap(String yeniIl) async {
    final eskiSehir = secilenSehir;
    SehirListesi guncelEk = List<String>.from(ekSehirler);

    if (yeniIl != eskiSehir) {
      if (guncelEk.contains(yeniIl)) {
        guncelEk.remove(yeniIl);
        if (!guncelEk.contains(eskiSehir) && guncelEk.length < maxEkSehirSayisi) {
          guncelEk.add(eskiSehir);
        }
      } else {
        if (!guncelEk.contains(eskiSehir) && guncelEk.length < maxEkSehirSayisi) {
          guncelEk.add(eskiSehir);
        }
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('secilenSehir', yeniIl);
    await prefs.setStringList('ekSehirler', guncelEk);

    setState(() {
      secilenSehir = yeniIl;
      ekSehirler = guncelEk;
      yukleniyor = true;
    });
    await _vakitleriCek(yeniIl);
  }

  Future<void> _diniGunHatirlaticiKontrolEt() async {
    if (!diniGunHatirlaticiAktif || _diniGunHatirlaticiGonderildi) return;
    final siradaki = VakitServisi.siradakiDiniGun(varsayilanDiniGunler);
    if (siradaki == null) return;

    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final hedef = DateTime(siradaki.tarih.year, siradaki.tarih.month, siradaki.tarih.day);
    final kalan = hedef.difference(bugun).inDays;

    if (kalan == 0 || kalan == 1) {
      _diniGunHatirlaticiGonderildi = true;
      await BildirimServisi.alarmBildirimiGonder(
        vakitAdi: 'Dini Gün',
        mesaj: kalan == 0
            ? 'Bugün ${siradaki.ad}!'
            : '${siradaki.ad} yarın (${VakitServisi.tarihFormatla(siradaki.tarih)}).',
        bildirimId: 777,
        bildirimlerAktif: bildirimlerAktif,
      );
    }
  }

  Future<void> _namazTakipKaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('namazTakipTarih', _bugunAnahtari());
    await prefs.setString('namazTakipJson', jsonEncode(gunlukKilinanVakitler));
    await prefs.setInt('kazaNamaziSayisi', kazaNamaziSayisi);
  }

  Future<void> _zikirDurumKaydet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('zikirSayisi', zikirSayisi);
    await prefs.setInt('zikirHedefi', zikirHedefi);
    await prefs.setString('seciliZikirMetni', seciliZikirMetni);
  }

  Future<void> _vakitleriCek([String? ozelSehir]) async {
    try {
      final hedefSehir = ozelSehir ?? secilenSehir;
      final detay = await VakitServisi.bugunDetayVerisiniGetir(hedefSehir);
      final yeniHamVakitler = detay['vakitler'] as VakitHaritasi;
      final yeniHicri = (detay['hicriTarih'] as String?) ?? '';

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('secilenSehir', hedefSehir);
      await prefs.setString('vakitlerJson', jsonEncode(yeniHamVakitler));
      if (yeniHicri.isNotEmpty) {
        await prefs.setString('hicriTarihStr', yeniHicri);
      }

      if (!mounted) return;
      setState(() {
        _hamVakitler = yeniHamVakitler;
        vakitler = VakitServisi.vakitHaritasinaKaydirmaUygula(
          yeniHamVakitler,
          vakitKaydirmaDakika,
        );
        if (yeniHicri.isNotEmpty) hicriTarihStr = yeniHicri;
        yukleniyor = false;
        hataMesaji = '';
      });

      _sayaciBaslat();
      unawaited(_vakitBildirimleriniSenkronizeEt());
    } catch (_) {
      if (vakitler.isEmpty && mounted) {
        setState(() {
          hataMesaji = 'İnternet bağlantısı yok veya veri çekilemedi!';
          yukleniyor = false;
        });
      }
    }
  }

  void _sayaciBaslat() {
    _timer?.cancel();
    _sayacGuncelle();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _sayacGuncelle());
  }

  Future<void> _sayacGuncelle() async {
    if (vakitler.isEmpty) return;

    await _gunDegisiminiKontrolEt();

    final hesap = VakitServisi.siradakiVakitVeSureHesapla(vakitler, DateTime.now());
    final sonrakiVakit = (hesap['sonrakiVakit'] as String?) ?? 'İmsak';
    final formatliSure = (hesap['kalanSure'] as String?) ?? '00:00:00';
    final kalanDakika = (hesap['kalanDakika'] as int?) ?? 0;
    final oran = (hesap['ilerlemeOrani'] as double?) ?? 0.0;
    final hedefIso = (hesap['hedefZamanIso'] as String?) ?? '';
    final hedefEpochMs =
        DateTime.tryParse(hedefIso)?.millisecondsSinceEpoch ?? 0;

    if (mounted) {
      setState(() {
        sonrakiVakitAdi = sonrakiVakit;
        kalanSureStr = formatliSure;
        ilerlemeOrani = oran;
      });
    }

    final vakitDegistiMi = _sonBildirimVakti != sonrakiVakit;
    if (_sonBildirimDakikasi < 0 ||
        _sonBildirimDakikasi != kalanDakika ||
        vakitDegistiMi) {
      _sonBildirimDakikasi = kalanDakika;
      _sonBildirimVakti = sonrakiVakit;
      unawaited(
        BildirimServisi.kaliciSayacBildirimiGuncelle(
          sehir: secilenSehir,
          sonrakiVakit: sonrakiVakit,
          kalanSure: formatliSure,
          kalanDakika: kalanDakika,
          hedefEpochMs: hedefEpochMs,
          vakitSaatleri: vakitler,
          widgetRengi: _accentColor,
          bildirimlerAktif: bildirimlerAktif,
        ),
      );
    }

    await _widgetSenkronizeEt(sonrakiVakit, formatliSure);
  }

  void _zikirmatikAc(BuildContext context) {
    final zikirler = ['Sübhanallah', 'Elhamdülillah', 'Allahu Ekber', 'Estağfirullah'];
    final hedefler = [33, 99, 100];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _textColor.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Dijital Zikirmatik',
                    style: TextStyle(color: _textColor, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: zikirler.map((z) {
                      final secili = seciliZikirMetni == z;
                      return ChoiceChip(
                        label: Text(z),
                        selected: secili,
                        selectedColor: _accentColor,
                        labelStyle: TextStyle(
                          color: secili ? Colors.black : _textColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        backgroundColor: _bgColor,
                        onSelected: (_) async {
                          setState(() => seciliZikirMetni = z);
                          setSheetState(() {});
                          await _zikirDurumKaydet();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: hedefler.map((h) {
                      final secili = zikirHedefi == h;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text('Hedef: $h'),
                          selected: secili,
                          selectedColor: _primaryColor,
                          labelStyle: TextStyle(
                            color: secili ? Colors.white : _textColor,
                            fontSize: 12,
                          ),
                          backgroundColor: _bgColor,
                          onSelected: (_) async {
                            setState(() => zikirHedefi = h);
                            setSheetState(() {});
                            await _zikirDurumKaydet();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      setState(() {
                        zikirSayisi++;
                        if (zikirSayisi == zikirHedefi) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('$seciliZikirMetni için $zikirHedefi hedefine ulaşıldı!'),
                            ),
                          );
                        }
                      });
                      setSheetState(() {});
                      await _zikirDurumKaydet();
                    },
                    child: Container(
                      width: 168,
                      height: 168,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _bgColor,
                        border: Border.all(color: _accentColor, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: _accentColor.withValues(alpha: 0.22),
                            blurRadius: 18,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$zikirSayisi',
                            style: TextStyle(
                              color: _accentColor,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '/ $zikirHedefi',
                            style: TextStyle(
                              color: _textColor.withValues(alpha: 0.7),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Dokun',
                            style: TextStyle(
                              color: _textColor.withValues(alpha: 0.55),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton.icon(
                    onPressed: () async {
                      setState(() => zikirSayisi = 0);
                      setSheetState(() {});
                      await _zikirDurumKaydet();
                    },
                    icon: Icon(Icons.refresh, color: _accentColor),
                    label: Text('Sayacı Sıfırla', style: TextStyle(color: _accentColor)),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _namazTakibiAc(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final kilinanAdet = gunlukKilinanVakitler.values.where((v) => v).length;
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Günlük Namaz & Kaza Takibi ($kilinanAdet/5)',
                    style: TextStyle(color: _textColor, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...VakitServisi.besVakitListesi.map((v) {
                    final ok = gunlukKilinanVakitler[v] ?? false;
                    return CheckboxListTile(
                      dense: true,
                      activeColor: _accentColor,
                      checkColor: Colors.black,
                      title: Text(v, style: TextStyle(color: _textColor)),
                      value: ok,
                      onChanged: (val) async {
                        setState(() => gunlukKilinanVakitler[v] = val ?? false);
                        setSheetState(() {});
                        await _namazTakipKaydet();
                      },
                    );
                  }),
                  Divider(color: _textColor.withValues(alpha: 0.12)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kaza Namazı Sayacı: $kazaNamaziSayisi',
                        style: TextStyle(
                          color: _accentColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline, color: _accentColor),
                            onPressed: kazaNamaziSayisi > 0
                                ? () async {
                                    setState(() => kazaNamaziSayisi--);
                                    setSheetState(() {});
                                    await _namazTakipKaydet();
                                  }
                                : null,
                          ),
                          IconButton(
                            icon: Icon(Icons.add_circle_outline, color: _accentColor),
                            onPressed: () async {
                              setState(() => kazaNamaziSayisi++);
                              setSheetState(() {});
                              await _namazTakipKaydet();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _esmaVeDualarAc(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return DefaultTabController(
          length: 2,
          child: SizedBox(
            height: 470,
            child: Column(
              children: [
                const SizedBox(height: 8),
                TabBar(
                  labelColor: _accentColor,
                  unselectedLabelColor: _textColor.withValues(alpha: 0.65),
                  indicatorColor: _accentColor,
                  tabs: const [
                    Tab(text: 'Esma-ül Hüsna'),
                    Tab(text: 'Vakit Duaları'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: esmaUlHusnaListesi.length,
                        separatorBuilder: (_, __) =>
                            Divider(color: _textColor.withValues(alpha: 0.1), height: 1),
                        itemBuilder: (_, i) {
                          final item = esmaUlHusnaListesi[i];
                          return ListTile(
                            dense: true,
                            title: Text(
                              item['isim'] ?? '',
                              style: TextStyle(
                                color: _accentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              item['anlam'] ?? '',
                              style: TextStyle(color: _textColor.withValues(alpha: 0.8)),
                            ),
                          );
                        },
                      ),
                      ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: vakitDualariListesi.length,
                        separatorBuilder: (_, __) =>
                            Divider(color: _textColor.withValues(alpha: 0.12), height: 12),
                        itemBuilder: (_, i) {
                          final d = vakitDualariListesi[i];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d['baslik'] ?? '',
                                style: TextStyle(
                                  color: _accentColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                d['arapca'] ?? '',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: _textColor,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                d['meal'] ?? '',
                                style: TextStyle(
                                  color: _textColor.withValues(alpha: 0.8),
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _satirTarihEtiketi(Map<String, dynamic> row, DateTime simdi) {
    final hamTarih = (row['tarih'] ?? row['date'] ?? '').toString().trim();
    if (hamTarih.isNotEmpty) {
      final parsed = DateTime.tryParse(hamTarih);
      if (parsed != null) {
        final gunStr = parsed.day.toString().padLeft(2, '0');
        final ayStr = parsed.month.toString().padLeft(2, '0');
        return '$gunStr.$ayStr.${parsed.year}';
      }
      return hamTarih;
    }

    final gunVal = row['gun'];
    final gunInt = gunVal is int ? gunVal : int.tryParse(gunVal?.toString() ?? '') ?? 1;
    final ayInt = int.tryParse((row['ay'] ?? row['month'] ?? '').toString()) ?? simdi.month;
    final yilInt = int.tryParse((row['yil'] ?? row['year'] ?? '').toString()) ?? simdi.year;
    return '${gunInt.toString().padLeft(2, '0')}.${ayInt.toString().padLeft(2, '0')}.$yilInt';
  }

  void _aylikVakitlerAc(BuildContext context) {
    final simdi = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SizedBox(
          height: 490,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            child: Column(
              children: [
                Text(
                  '$secilenSehir • Aylık Vakitler (${simdi.month}/${simdi.year})',
                  style: TextStyle(color: _textColor, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: FutureBuilder<AylikVakitListesi>(
                    future: VakitServisi.aylikVakitleriGetir(
                      sehir: secilenSehir,
                      yil: simdi.year,
                      ay: simdi.month,
                      kaydirmaDakika: vakitKaydirmaDakika,
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(child: CircularProgressIndicator(color: _accentColor));
                      }
                      if (snapshot.hasError || !snapshot.hasData) {
                        return Center(
                          child: Text(
                            'Aylık vakitler yüklenemedi.',
                            style: TextStyle(color: _textColor.withValues(alpha: 0.75)),
                          ),
                        );
                      }

                      final liste = snapshot.data!;
                      return ListView.separated(
                        itemCount: liste.length,
                        separatorBuilder: (_, __) =>
                            Divider(color: _textColor.withValues(alpha: 0.1), height: 1),
                        itemBuilder: (_, idx) {
                          final row = liste[idx];
                          final tarihEtiketi = _satirTarihEtiketi(row, simdi);
                          return ListTile(
                            dense: true,
                            leading: Text(
                              tarihEtiketi,
                              style: TextStyle(
                                color: _accentColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                            title: Text(
                              'İmsak ${row['İmsak']} • Öğle ${row['Öğle']} • İkindi ${row['İkindi']}',
                              style: TextStyle(color: _textColor, fontSize: 12),
                            ),
                            subtitle: Text(
                              'Akşam ${row['Akşam']} • Yatsı ${row['Yatsı']} (${row['hicri']})',
                              style: TextStyle(
                                color: _textColor.withValues(alpha: 0.7),
                                fontSize: 11.5,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _temaSeciciAc(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tema Seç (${uygulamaTemalari.length} Tema)',
              style: TextStyle(color: _textColor, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: uygulamaTemalari.length,
                separatorBuilder: (_, __) => Divider(color: _textColor.withValues(alpha: 0.1), height: 1),
                itemBuilder: (context, index) {
                  final tema = uygulamaTemalari[index];
                  final secili = widget.temaIndex == tema.index;
                  return ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: tema.bg,
                      child: Icon(Icons.circle, color: tema.accent, size: 14),
                    ),
                    title: Text(
                      tema.ad,
                      style: TextStyle(
                        color: secili ? _accentColor : _textColor,
                        fontWeight: secili ? FontWeight.bold : FontWeight.w500,
                      ),
                    ),
                    subtitle: Text(
                      tema.aciklama,
                      style: TextStyle(color: _textColor.withValues(alpha: 0.68), fontSize: 11.5),
                    ),
                    trailing: secili ? Icon(Icons.check_circle, color: _accentColor, size: 20) : null,
                    onTap: () async {
                      await widget.onTemaDegis(tema.index);
                      if (ctx.mounted) Navigator.pop(ctx);
                      await _widgetSenkronizeEt(sonrakiVakitAdi, kalanSureStr);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _diniGunleriGoster(BuildContext context) {
    final simdi = DateTime.now();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final sirali = [...varsayilanDiniGunler]..sort((a, b) => a.tarih.compareTo(b.tarih));

    showModalBottomSheet(
      context: context,
      backgroundColor: _cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Dini Günler Takvimi',
              style: TextStyle(color: _textColor, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: sirali.length,
                separatorBuilder: (_, __) => Divider(color: _textColor.withValues(alpha: 0.1), height: 1),
                itemBuilder: (context, index) {
                  final gun = sirali[index];
                  final hedef = DateTime(gun.tarih.year, gun.tarih.month, gun.tarih.day);
                  final fark = hedef.difference(bugun).inDays;
                  final gecmisMi = fark < 0;

                  return ListTile(
                    dense: true,
                    leading: Icon(
                      gecmisMi ? Icons.check_circle_outline : Icons.event_note,
                      color: gecmisMi ? Colors.grey : _accentColor,
                      size: 20,
                    ),
                    title: Text(
                      gun.ad,
                      style: TextStyle(
                        color: gecmisMi ? _textColor.withValues(alpha: 0.5) : _textColor,
                        fontWeight: fark == 0 ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      VakitServisi.tarihFormatla(gun.tarih),
                      style: TextStyle(color: _textColor.withValues(alpha: 0.65), fontSize: 12),
                    ),
                    trailing: Text(
                      gecmisMi ? 'Geçti' : (fark == 0 ? 'Bugün' : '$fark Gün'),
                      style: TextStyle(
                        color: gecmisMi ? Colors.grey : _accentColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final simdi = DateTime.now();
    final yilBasi = DateTime(simdi.year, 1, 1);
    final gunIndex = gununAyetleri.isEmpty
        ? 0
        : simdi.difference(yilBasi).inDays.abs() % gununAyetleri.length;
    final aktifAyet = gununAyetleri.isEmpty
        ? const <String, String>{'ayet': '', 'sure': ''}
        : gununAyetleri[gunIndex];

    final siradaki = VakitServisi.siradakiDiniGun(varsayilanDiniGunler);
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);

    String diniGunButonMetni = 'Dini Günler';
    String diniGunTooltip = 'Dini Günler Takvimi';

    if (siradaki != null) {
      final hedefGun = DateTime(siradaki.tarih.year, siradaki.tarih.month, siradaki.tarih.day);
      final kalanGun = hedefGun.difference(bugun).inDays;
      diniGunButonMetni = kalanGun == 0 ? 'Bugün' : '$kalanGun Gün';
      diniGunTooltip = kalanGun == 0
          ? 'Bugün: ${siradaki.ad}'
          : "${siradaki.ad}'ne $kalanGun Gün";
    }

    final kibleDerece = VakitServisi.kibleAcisiHesapla(secilenSehir);
    final gosterilecekSehirler = [secilenSehir, ...ekSehirler.where((s) => s != secilenSehir)];

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text('Nida: Ezan Vakti', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: _textColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_outlined),
            tooltip: 'Aylık Vakitler',
            onPressed: () => _aylikVakitlerAc(context),
          ),
          IconButton(
            icon: const Icon(Icons.palette_outlined),
            tooltip: 'Temalar',
            onPressed: () => _temaSeciciAc(context),
          ),
          IconButton(
            icon: const Icon(Icons.explore_outlined),
            tooltip: 'Kıble Pusulası',
            onPressed: () => kiblePusulasiAc(
              context: context,
              aktifSehir: secilenSehir,
              bgColor: _bgColor,
              cardColor: _cardColor,
              textColor: _textColor,
              accentColor: _accentColor,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AyarlarSayfasi(
                    mevcutIl: secilenSehir,
                    mevcutTamVakitAktif: tamVakitBildirimiAktif,
                    mevcutYarimSaatAktif: yarimSaatBildirimiAktif,
                    mevcutOzelBildirimAktif: ozelBildirimAktif,
                    mevcutOzelDakika: ozelBildirimDakika,
                    mevcutVakitKaydirmaDakika: vakitKaydirmaDakika,
                    mevcutBildirimSesiAktif: bildirimSesiAktif,
                    mevcutGununAyetiAktif: gununAyetiAktif,
                    mevcutVakitBarAktif: vakitBarAktif,
                    mevcutHicriAktif: hicriAktif,
                    mevcutDiniGunHatirlaticiAktif: diniGunHatirlaticiAktif,
                    mevcutVakitBildirimleri: vakitBildirimleri,
                    bgColor: _bgColor,
                    cardColor: _cardColor,
                    textColor: _textColor,
                    accentColor: _accentColor,
                    onVakitleriYenile: () => _vakitleriCek(),
                    onTestBildirimiGonder: () {
                      BildirimServisi.alarmBildirimiGonder(
                        vakitAdi: sonrakiVakitAdi.isEmpty ? 'Vakit' : sonrakiVakitAdi,
                        mesaj: bildirimSesiAktif
                            ? 'Test bildirimi (Sesli mod aktif).'
                            : 'Test bildirimi (Sessiz mod aktif).',
                        bildirimId: 999,
                        bildirimlerAktif: bildirimlerAktif,
                        sesAktifOverride: bildirimSesiAktif,
                      );
                    },
                    onBildirimSesiDegisti: (sesAcik) {
                      setState(() => bildirimSesiAktif = sesAcik);
                      unawaited(_vakitBildirimleriniSenkronizeEt());
                    },
                    onBildirimSesiSecimiDegisti: (yeniSesId) {
                      setState(() => bildirimSesiAktif = true);
                      unawaited(
                        _vakitBildirimleriniSenkronizeEt(sesIdOverride: yeniSesId),
                      );
                    },
                    onVakitKaydirmaDegisti: (yeniFark) {
                      setState(() {
                        vakitKaydirmaDakika = yeniFark;
                        if (_hamVakitler.isNotEmpty) {
                          vakitler = VakitServisi.vakitHaritasinaKaydirmaUygula(
                            _hamVakitler,
                            vakitKaydirmaDakika,
                          );
                        }
                      });
                      if (vakitler.isNotEmpty) {
                        _sayaciBaslat();
                        unawaited(_vakitBildirimleriniSenkronizeEt());
                      }
                    },
                    onGununAyetiDegisti: (ayetAcik) => setState(() => gununAyetiAktif = ayetAcik),
                    onVakitBarDegisti: (barAcik) => setState(() => vakitBarAktif = barAcik),
                    onHicriDegisti: (hAcik) => setState(() => hicriAktif = hAcik),
                    onDiniGunHatirlaticiDegisti: (dAcik) {
                      setState(() {
                        diniGunHatirlaticiAktif = dAcik;
                        if (dAcik) _diniGunHatirlaticiGonderildi = false;
                      });
                      if (dAcik) _diniGunHatirlaticiKontrolEt();
                    },
                    onVakitBildirimDegisti: (vakit, durum) {
                      setState(() => vakitBildirimleri[vakit] = durum);
                      unawaited(_vakitBildirimleriniSenkronizeEt());
                    },
                    onIlDegisti: (yeniIl) async {
                      await _sehreGecisYap(yeniIl);
                    },
                    onBildirimTurleriDegisti: ({
                      required bool tamVakit,
                      required bool yarimSaat,
                      required bool ozel,
                      required int ozelDakika,
                    }) {
                      setState(() {
                        tamVakitBildirimiAktif = tamVakit;
                        yarimSaatBildirimiAktif = yarimSaat;
                        ozelBildirimAktif = ozel;
                        ozelBildirimDakika = ozelDakika;
                      });
                      unawaited(_vakitBildirimleriniSenkronizeEt());
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: yukleniyor && vakitler.isEmpty
          ? Center(child: CircularProgressIndicator(color: _primaryColor))
          : hataMesaji.isNotEmpty
              ? Center(child: Text(hataMesaji, style: const TextStyle(color: Colors.red)))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            ...gosterilecekSehirler.map((il) {
                              final secili = il == secilenSehir;
                              final ekSehirMi = !secili && ekSehirler.contains(il);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: secili ? _accentColor : _cardColor,
                                    borderRadius: BorderRadius.circular(18),
                                    border: secili
                                        ? null
                                        : Border.all(color: _accentColor.withValues(alpha: 0.25)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.horizontal(
                                          left: const Radius.circular(18),
                                          right: Radius.circular(ekSehirMi ? 4 : 18),
                                        ),
                                        onTap: () => _sehreGecisYap(il),
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            left: 12,
                                            right: ekSehirMi ? 4 : 12,
                                            top: 7,
                                            bottom: 7,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (secili) ...[
                                                const Icon(Icons.check, size: 14, color: Colors.black),
                                                const SizedBox(width: 4),
                                              ],
                                              Text(
                                                il,
                                                style: TextStyle(
                                                  color: secili ? Colors.black : _textColor,
                                                  fontWeight: secili ? FontWeight.bold : FontWeight.w500,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (ekSehirMi)
                                        InkWell(
                                          borderRadius: const BorderRadius.horizontal(
                                            right: Radius.circular(18),
                                          ),
                                          onTap: () async {
                                            await _ekSehriKaldir(il);
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('$il kaldırıldı.')),
                                              );
                                            }
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 2,
                                              right: 9,
                                              top: 7,
                                              bottom: 7,
                                            ),
                                            child: Icon(
                                              Icons.close,
                                              size: 14,
                                              color: _textColor.withValues(alpha: 0.8),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            ActionChip(
                              avatar: Icon(
                                Icons.add_location_alt_outlined,
                                size: 16,
                                color: _accentColor,
                              ),
                              label: Text(
                                ekSehirler.length < maxEkSehirSayisi
                                    ? '+ Şehir Ekle (${ekSehirler.length}/$maxEkSehirSayisi)'
                                    : 'Şehir Değiştir (${ekSehirler.length}/$maxEkSehirSayisi)',
                                style: TextStyle(
                                  color: _accentColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                              backgroundColor: _cardColor,
                              side: BorderSide(color: _accentColor.withValues(alpha: 0.45)),
                              onPressed: () => _ekSehirEkleDialogAc(context),
                            ),
                          ],
                        ),
                      ),
                      if (hicriAktif && hicriTarihStr.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '$secilenSehir • Hicri: $hicriTarihStr',
                          style: TextStyle(
                            color: _textColor.withValues(alpha: 0.75),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      if (gununAyetiAktif) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _accentColor.withValues(alpha: 0.35)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.menu_book, color: _accentColor, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Günün Ayeti',
                                    style: TextStyle(color: _accentColor, fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '"${aktifAyet['ayet'] ?? ''}"',
                                style: TextStyle(color: _textColor, fontSize: 13, fontStyle: FontStyle.italic),
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '— ${aktifAyet['sure'] ?? ''}',
                                  style: TextStyle(color: _textColor.withValues(alpha: 0.7), fontSize: 11, fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _bannerGradient,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${sonrakiVakitAdi.isEmpty ? 'İmsak' : sonrakiVakitAdi} Vaktine Kalan Süre',
                              style: const TextStyle(color: Colors.white70, fontSize: 15),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              kalanSureStr,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 38,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                              ),
                            ),
                            if (vakitBarAktif) ...[
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: ilerlemeOrani.clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: Colors.white24,
                                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListView.builder(
                        itemCount: vakitler.length,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemBuilder: (context, index) {
                          final vakitAdi = vakitler.keys.elementAt(index);
                          final vakitSaati = vakitler.values.elementAt(index);
                          final isNext = vakitAdi == sonrakiVakitAdi;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: isNext ? _cardColor : _cardColor.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(12),
                              border: isNext ? Border.all(color: _accentColor, width: 1.5) : null,
                            ),
                            child: ListTile(
                              dense: true,
                              title: Text(
                                vakitAdi,
                                style: TextStyle(
                                  color: isNext ? _accentColor : _textColor,
                                  fontWeight: isNext ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              trailing: Text(
                                vakitSaati,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isNext ? _accentColor : _textColor.withValues(alpha: 0.75),
                                  fontWeight: isNext ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: _kisaAksiyonKart(
                              ikon: Icons.touch_app,
                              baslik: 'Zikir ($zikirSayisi)',
                              onTap: () => _zikirmatikAc(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _kisaAksiyonKart(
                              ikon: Icons.check_box_outlined,
                              baslik: 'Namaz Takip',
                              onTap: () => _namazTakibiAc(context),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _kisaAksiyonKart(
                              ikon: Icons.auto_awesome,
                              baslik: 'Esma & Dua',
                              onTap: () => _esmaVeDualarAc(context),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: _cardColor,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: _accentColor.withValues(alpha: 0.4)),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => kiblePusulasiAc(
                                  context: context,
                                  aktifSehir: secilenSehir,
                                  bgColor: _bgColor,
                                  cardColor: _cardColor,
                                  textColor: _textColor,
                                  accentColor: _accentColor,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.explore, color: _accentColor, size: 20),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Kıble (${kibleDerece.toStringAsFixed(0)}°)',
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: _textColor,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Tooltip(
                              message: diniGunTooltip,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _cardColor,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: _accentColor.withValues(alpha: 0.4)),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => _diniGunleriGoster(context),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.event_note, color: _accentColor, size: 20),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            diniGunButonMetni,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: _accentColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _kisaAksiyonKart({
    required IconData ikon,
    required String baslik,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accentColor.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ikon, color: _accentColor, size: 17),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  baslik,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}