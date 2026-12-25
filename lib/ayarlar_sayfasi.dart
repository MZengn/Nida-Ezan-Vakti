import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'servisler/bildirim_servisi.dart';
import 'servisler/vakit_servisi.dart';
import 'veriler/uygulama_verileri.dart';

class AyarlarSayfasi extends StatefulWidget {
  final String mevcutIl;
  final bool mevcutTamVakitAktif;
  final bool mevcutYarimSaatAktif;
  final bool mevcutOzelBildirimAktif;
  final int mevcutOzelDakika;
  final int mevcutVakitKaydirmaDakika;
  final bool mevcutBildirimSesiAktif;
  final bool mevcutGununAyetiAktif;
  final bool mevcutVakitBarAktif;
  final bool mevcutHicriAktif;
  final bool mevcutDiniGunHatirlaticiAktif;
  final Map<String, bool> mevcutVakitBildirimleri;
  final Color bgColor;
  final Color cardColor;
  final Color textColor;
  final Color accentColor;
  final Function(String) onIlDegisti;
  final void Function({
    required bool tamVakit,
    required bool yarimSaat,
    required bool ozel,
    required int ozelDakika,
  }) onBildirimTurleriDegisti;
  final Function(bool)? onBildirimSesiDegisti;
  final Function(String)? onBildirimSesiSecimiDegisti;
  final Function(int)? onVakitKaydirmaDegisti;
  final Function(bool)? onGununAyetiDegisti;
  final Function(bool)? onVakitBarDegisti;
  final Function(bool)? onHicriDegisti;
  final Function(bool)? onDiniGunHatirlaticiDegisti;
  final Function(String, bool)? onVakitBildirimDegisti;
  final VoidCallback? onVakitleriYenile;
  final VoidCallback? onTestBildirimiGonder;
  final VoidCallback? onIlkAcilisiSifirla;

  const AyarlarSayfasi({
    super.key,
    required this.mevcutIl,
    this.mevcutTamVakitAktif = true,
    this.mevcutYarimSaatAktif = false,
    this.mevcutOzelBildirimAktif = false,
    this.mevcutOzelDakika = 10,
    this.mevcutVakitKaydirmaDakika = 0,
    this.mevcutBildirimSesiAktif = true,
    this.mevcutGununAyetiAktif = true,
    this.mevcutVakitBarAktif = true,
    this.mevcutHicriAktif = true,
    this.mevcutDiniGunHatirlaticiAktif = true,
    this.mevcutVakitBildirimleri = const {
      'İmsak': true,
      'Öğle': true,
      'İkindi': true,
      'Akşam': true,
      'Yatsı': true,
    },
    this.bgColor = const Color(0xFF0F172A),
    this.cardColor = const Color(0xFF1E293B),
    this.textColor = Colors.white,
    this.accentColor = Colors.amber,
    required this.onIlDegisti,
    required this.onBildirimTurleriDegisti,
    this.onBildirimSesiDegisti,
    this.onBildirimSesiSecimiDegisti,
    this.onVakitKaydirmaDegisti,
    this.onGununAyetiDegisti,
    this.onVakitBarDegisti,
    this.onHicriDegisti,
    this.onDiniGunHatirlaticiDegisti,
    this.onVakitBildirimDegisti,
    this.onVakitleriYenile,
    this.onTestBildirimiGonder,
    this.onIlkAcilisiSifirla,
  });

  @override
  State<AyarlarSayfasi> createState() => _AyarlarSayfasiState();
}

class _AyarlarSayfasiState extends State<AyarlarSayfasi> {
  late String seciliIl;
  late bool tamVakitAktif;
  late bool yarimSaatAktif;
  late bool ozelBildirimAktif;
  late int ozelDakika;
  late int vakitKaydirmaDakika;
  late bool otomatikYenileme;
  late bool bildirimSesiAktif;
  String seciliBildirimSesi = BildirimServisi.varsayilanSesId;
  late bool gununAyetiAktif;
  late bool vakitBarAktif;
  late bool hicriAktif;
  late bool diniGunHatirlaticiAktif;
  late Map<String, bool> vakitBildirimleri;
  bool _vakitBazliAcik = false;
  bool _testBildirimiGonderiliyor = false;
  late TextEditingController _ozelDakikaController;

  @override
  void initState() {
    super.initState();
    seciliIl = widget.mevcutIl;
    tamVakitAktif = widget.mevcutTamVakitAktif;
    yarimSaatAktif = widget.mevcutYarimSaatAktif;
    ozelBildirimAktif = widget.mevcutOzelBildirimAktif;
    ozelDakika = widget.mevcutOzelDakika > 0 ? widget.mevcutOzelDakika : 10;
    vakitKaydirmaDakika = widget.mevcutVakitKaydirmaDakika.clamp(-5, 15);
    bildirimSesiAktif = widget.mevcutBildirimSesiAktif;
    gununAyetiAktif = widget.mevcutGununAyetiAktif;
    vakitBarAktif = widget.mevcutVakitBarAktif;
    hicriAktif = widget.mevcutHicriAktif;
    diniGunHatirlaticiAktif = widget.mevcutDiniGunHatirlaticiAktif;
    vakitBildirimleri = Map<String, bool>.from(widget.mevcutVakitBildirimleri);
    otomatikYenileme = true;
    _ozelDakikaController = TextEditingController(text: ozelDakika.toString());
    _kayitliAyarlariYukle();
  }

  Future<void> _kayitliAyarlariYukle() async {
    final prefs = await SharedPreferences.getInstance();
    final kayitliDakika = prefs.getInt('ozelBildirimDakika');
    final kayitliTamVakit = prefs.getBool('tamVakitBildirimiAktif');
    final kayitliYarimSaat = prefs.getBool('yarimSaatBildirimiAktif');
    final kayitliOzelAktif = prefs.getBool('ozelBildirimAktif');
    final kayitliOtoYenile = prefs.getBool('otomatikYenileme');
    final kayitliSes = prefs.getBool('bildirimSesiAktif');
    final kayitliSesId = await BildirimServisi.seciliSesiGetir();
    final kayitliKaydirma = prefs.getInt('vakitKaydirmaDakika');
    final kayitliAyet = prefs.getBool('gununAyetiAktif');
    final kayitliBar = prefs.getBool('vakitBarAktif');
    final kayitliHicri = prefs.getBool('hicriAktif');
    final kayitliDiniHatirlatici = prefs.getBool('diniGunHatirlaticiAktif');

    if (!mounted) return;
    setState(() {
      if (kayitliDakika != null && kayitliDakika >= 1 && kayitliDakika <= 180) {
        ozelDakika = kayitliDakika;
        _ozelDakikaController.text = kayitliDakika.toString();
      }
      if (kayitliTamVakit != null) tamVakitAktif = kayitliTamVakit;
      if (kayitliYarimSaat != null) yarimSaatAktif = kayitliYarimSaat;
      if (kayitliOzelAktif != null) ozelBildirimAktif = kayitliOzelAktif;
      if (kayitliOtoYenile != null) otomatikYenileme = kayitliOtoYenile;
      if (kayitliSes != null) bildirimSesiAktif = kayitliSes;
      seciliBildirimSesi = kayitliSesId;
      if (kayitliKaydirma != null) {
        vakitKaydirmaDakika = kayitliKaydirma.clamp(-5, 15);
      }
      if (kayitliAyet != null) gununAyetiAktif = kayitliAyet;
      if (kayitliBar != null) vakitBarAktif = kayitliBar;
      if (kayitliHicri != null) hicriAktif = kayitliHicri;
      if (kayitliDiniHatirlatici != null) {
        diniGunHatirlaticiAktif = kayitliDiniHatirlatici;
      }
      for (final v in VakitServisi.besVakitListesi) {
        final k = prefs.getBool('vakitBildirim_$v');
        if (k != null) vakitBildirimleri[v] = k;
      }
    });
  }

  @override
  void dispose() {
    _ozelDakikaController.dispose();
    super.dispose();
  }

  Future<void> _bildirimSesiSeciciAc() async {
    String geciciSecim = seciliBildirimSesi;

    final onaylananSes = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: widget.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bildirim Sesi Seç',
                    style: TextStyle(
                      color: widget.textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Seçtiğin ses hem Android hem iOS bildirimlerinde aktif olur.',
                    style: TextStyle(
                      color: widget.textColor.withValues(alpha: 0.7),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...BildirimServisi.sesSecenekleri.entries.map((entry) {
                    final secili = geciciSecim == entry.key;
                    return RadioListTile<String>(
                      value: entry.key,
                      groupValue: geciciSecim,
                      activeColor: widget.accentColor,
                      title: Text(
                        entry.value,
                        style: TextStyle(
                          color: widget.textColor,
                          fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        entry.key,
                        style: TextStyle(
                          color: widget.textColor.withValues(alpha: 0.55),
                          fontSize: 11.5,
                        ),
                      ),
                      onChanged: (val) {
                        if (val == null) return;
                        setModalState(() => geciciSecim = val);
                      },
                    );
                  }),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.accentColor,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(ctx, geciciSecim),
                      child: const Text(
                        'Bu Sesi Aktifleştir',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (onaylananSes == null || !mounted) return;

    await BildirimServisi.seciliSesiKaydet(onaylananSes);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('bildirimSesiAktif', true);

    setState(() {
      seciliBildirimSesi = onaylananSes;
      bildirimSesiAktif = true;
    });

    widget.onBildirimSesiDegisti?.call(true);
    widget.onBildirimSesiSecimiDegisti?.call(onaylananSes);

    await BildirimServisi.alarmBildirimiGonder(
      vakitAdi: 'Test',
      mesaj: '${BildirimServisi.sesSecenekleri[onaylananSes]} aktif edildi.',
      bildirimId: 999,
      bildirimlerAktif: true,
      sesAktifOverride: true,
      sesIdOverride: onaylananSes,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${BildirimServisi.sesSecenekleri[onaylananSes]} aktifleşti ve test bildirimi gönderildi.',
        ),
      ),
    );
  }

  Future<void> _testBildirimiTetikle() async {
    if (_testBildirimiGonderiliyor) return;
    setState(() => _testBildirimiGonderiliyor = true);

    widget.onTestBildirimiGonder?.call();

    final plugin = FlutterLocalNotificationsPlugin();
    bool? izinVerildi = true;
    final aktifSesId = await BildirimServisi.seciliSesiGetir();

    try {
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await plugin.initialize(
        const InitializationSettings(iOS: darwinInit, macOS: darwinInit),
      );

      if (Platform.isIOS) {
        final iosPlugin = plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
        izinVerildi = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: bildirimSesiAktif,
        );
        debugPrint('iOS Bildirim İzni: $izinVerildi');
      }

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          bildirimSesiAktif
              ? 'namaz_alarm_${aktifSesId}_v1'
              : 'namaz_alarm_kanal_sessiz',
          bildirimSesiAktif
              ? 'Namaz Alarmları (${BildirimServisi.sesSecenekleri[aktifSesId] ?? aktifSesId})'
              : 'Namaz Alarmları (Sessiz)',
          channelDescription: 'Namaz vakitlerine kalan süre ve vakit giriş uyarıları',
          importance: Importance.max,
          priority: Priority.high,
          playSound: bildirimSesiAktif,
          sound: bildirimSesiAktif
              ? RawResourceAndroidNotificationSound(aktifSesId)
              : null,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: bildirimSesiAktif,
          sound: bildirimSesiAktif ? '$aktifSesId.caf' : null,
        ),
      );

      await plugin.show(
        999,
        'Nida Test',
        bildirimSesiAktif
            ? 'Yerel bildirim çalışıyor (${BildirimServisi.sesSecenekleri[aktifSesId] ?? aktifSesId}).'
            : 'Yerel bildirim çalışıyor (Sessiz).',
        details,
      );

      if (!mounted) return;
      final mesaj = izinVerildi == false
          ? 'iOS bildirim izni kapalı görünüyor. Ayarlar > Bildirimler kontrol edin.'
          : 'Test bildirimi gönderildi. Görmezseniz uygulamayı arka plana alın.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
    } catch (e) {
      debugPrint('Yerel test bildirimi hatası: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Test bildirimi gönderilemedi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _testBildirimiGonderiliyor = false);
      }
    }
  }

  Future<void> _bildirimTurleriniKaydet({
    bool? tamVakit,
    bool? yarimSaat,
    bool? ozel,
    int? dakika,
  }) async {
    final yeniTam = tamVakit ?? tamVakitAktif;
    final yeniYarim = yarimSaat ?? yarimSaatAktif;
    final yeniOzel = ozel ?? ozelBildirimAktif;
    final yeniDakika = dakika ?? ozelDakika;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('tamVakitBildirimiAktif', yeniTam);
    await prefs.setBool('yarimSaatBildirimiAktif', yeniYarim);
    await prefs.setBool('ozelBildirimAktif', yeniOzel);
    await prefs.setInt('ozelBildirimDakika', yeniDakika);

    widget.onBildirimTurleriDegisti(
      tamVakit: yeniTam,
      yarimSaat: yeniYarim,
      ozel: yeniOzel,
      ozelDakika: yeniDakika,
    );
  }

  Future<void> _anahtarAyariKaydet(String anahtar, bool deger) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(anahtar, deger);
  }

  Future<void> _vakitKaydirmaKaydet(int yeniFark) async {
    final gecerliFark = yeniFark.clamp(-5, 15);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('vakitKaydirmaDakika', gecerliFark);
    setState(() => vakitKaydirmaDakika = gecerliFark);
    widget.onVakitKaydirmaDegisti?.call(gecerliFark);
  }

  String _kaydirmaEtiketi(int dakika) {
    if (dakika == 0) return '0 dk (Tam API saati)';
    if (dakika > 0) return '+$dakika dk (İleri)';
    return '$dakika dk (Geri)';
  }

  Future<void> _ozelDakikaKaydet() async {
    final girilen = int.tryParse(_ozelDakikaController.text.trim());
    if (girilen == null || girilen < 1 || girilen > 180) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen 1 ile 180 arasında bir dakika girin.'),
        ),
      );
      return;
    }

    setState(() {
      ozelDakika = girilen;
      ozelBildirimAktif = true;
    });
    await _bildirimTurleriniKaydet(ozel: true, dakika: girilen);
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Özel bildirim aktif: Vakte $girilen dk kala bildirim gelecek.'),
      ),
    );
  }

  void _ilSecimPenceresiAc(BuildContext context) {
    final SehirListesi tumIller = turkiyeSehirKoordinatlari.keys.toList()..sort();
    SehirListesi filtrelenmisIller = List<String>.from(tumIller);

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: widget.cardColor,
              title: Text('İl Seçin', style: TextStyle(color: widget.textColor)),
              content: SizedBox(
                width: double.maxFinite,
                height: 400,
                child: Column(
                  children: [
                    TextField(
                      style: TextStyle(color: widget.textColor),
                      decoration: InputDecoration(
                        hintText: 'Şehir Ara...',
                        hintStyle: TextStyle(color: widget.textColor.withValues(alpha: 0.5)),
                        prefixIcon: Icon(Icons.search, color: widget.accentColor),
                        filled: true,
                        fillColor: widget.bgColor,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (value) {
                        final aranan = turkceAramaNormalize(value);
                        setStateDialog(() {
                          filtrelenmisIller = tumIller
                              .where((il) => turkceAramaNormalize(il).contains(aranan))
                              .toList();
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        itemCount: filtrelenmisIller.length,
                        itemBuilder: (context, index) {
                          return ListTile(
                            title: Text(
                              filtrelenmisIller[index],
                              style: TextStyle(color: widget.textColor),
                            ),
                            onTap: () {
                              final secilen = filtrelenmisIller[index];
                              setState(() => seciliIl = secilen);
                              widget.onIlDegisti(secilen);
                              Navigator.pop(context);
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

  Widget _bolumBasligi(String baslik) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6, left: 4),
      child: Text(
        baslik.toUpperCase(),
        style: TextStyle(
          color: widget.accentColor,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int acikVakitSayisi = VakitServisi.besVakitListesi
        .where((v) => vakitBildirimleri[v] ?? true)
        .length;
    final aktifSesEtiketi =
        BildirimServisi.sesSecenekleri[seciliBildirimSesi] ?? 'Bildirim Sesi 1';

    return Scaffold(
      backgroundColor: widget.bgColor,
      appBar: AppBar(
        title: const Text('Ayarlar'),
        backgroundColor: Colors.transparent,
        foregroundColor: widget.textColor,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _bolumBasligi('Konum ve Vakitler'),
          Container(
            decoration: BoxDecoration(
              color: widget.cardColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.location_city, color: widget.accentColor),
                  title: Text('İl Seçimi', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    seciliIl,
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.7)),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: widget.textColor.withValues(alpha: 0.5),
                  ),
                  onTap: () => _ilSecimPenceresiAc(context),
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.tune, color: widget.accentColor),
                  title: Text('Vakit İnce Ayarı', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    _kaydirmaEtiketi(vakitKaydirmaDakika),
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.7), fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.remove_circle_outline, color: widget.accentColor),
                        onPressed: vakitKaydirmaDakika > -5
                            ? () => _vakitKaydirmaKaydet(vakitKaydirmaDakika - 1)
                            : null,
                      ),
                      Text(
                        '$vakitKaydirmaDakika dk',
                        style: TextStyle(
                          color: widget.textColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.add_circle_outline, color: widget.accentColor),
                        onPressed: vakitKaydirmaDakika < 15
                            ? () => _vakitKaydirmaKaydet(vakitKaydirmaDakika + 1)
                            : null,
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(Icons.sync, color: widget.accentColor),
                  title: Text('Otomatik Vakit Güncelleme', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Uygulama açıldığında vakitleri senkronize et',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: otomatikYenileme,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) {
                    setState(() => otomatikYenileme = val);
                    _anahtarAyariKaydet('otomatikYenileme', val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.refresh, color: widget.accentColor),
                  title: Text('Vakitleri Şimdi Yenile', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    '$seciliIl için güncel vakitleri çek',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  onTap: () {
                    widget.onVakitleriYenile?.call();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$seciliIl vakitleri güncelleniyor...')),
                    );
                  },
                ),
              ],
            ),
          ),
          _bolumBasligi('Bildirimler'),
          Container(
            decoration: BoxDecoration(
              color: widget.cardColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.notifications_active, color: widget.accentColor),
                  title: Text('Tam Vaktinde', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Vakit girdiğinde bildirim gönder',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: tamVakitAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => tamVakitAktif = val);
                    await _bildirimTurleriniKaydet(tamVakit: val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(Icons.hourglass_bottom, color: widget.accentColor),
                  title: Text('Yarım Saat Kala', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Vakte 30 dakika kala bildirim gönder',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: yarimSaatAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => yarimSaatAktif = val);
                    await _bildirimTurleriniKaydet(yarimSaat: val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(Icons.timer_outlined, color: widget.accentColor),
                  title: Text('Özel Süre Bildirimi', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Vakte $ozelDakika dakika kala bildirim gönder',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: ozelBildirimAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => ozelBildirimAktif = val);
                    await _bildirimTurleriniKaydet(ozel: val);
                  },
                ),
                if (ozelBildirimAktif)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: widget.bgColor.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: widget.accentColor.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ozelDakikaController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(3),
                              ],
                              style: TextStyle(
                                color: widget.textColor,
                                fontWeight: FontWeight.bold,
                              ),
                              decoration: InputDecoration(
                                labelText: 'Kaç dakika kala?',
                                labelStyle: TextStyle(
                                  color: widget.textColor.withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                                suffixText: 'dk kala',
                                suffixStyle: TextStyle(
                                  color: widget.accentColor,
                                  fontWeight: FontWeight.bold,
                                ),
                                filled: true,
                                fillColor: widget.cardColor,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (_) => _ozelDakikaKaydet(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: widget.accentColor,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: _ozelDakikaKaydet,
                            child: const Text(
                              'Kaydet',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.alarm_on, color: widget.accentColor),
                  title: Text('Vakit Bazlı Bildirimler', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    '$acikVakitSayisi/5 vakit aktif',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  trailing: Icon(
                    _vakitBazliAcik ? Icons.expand_less : Icons.expand_more,
                    color: widget.accentColor,
                  ),
                  onTap: () => setState(() => _vakitBazliAcik = !_vakitBazliAcik),
                ),
                if (_vakitBazliAcik)
                  Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    decoration: BoxDecoration(
                      color: widget.bgColor.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.accentColor.withValues(alpha: 0.22)),
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < VakitServisi.besVakitListesi.length; i++) ...[
                          if (i > 0)
                            Divider(height: 1, color: widget.textColor.withValues(alpha: 0.08)),
                          Builder(
                            builder: (context) {
                              final vakit = VakitServisi.besVakitListesi[i];
                              final aktif = vakitBildirimleri[vakit] ?? true;
                              return SwitchListTile(
                                dense: true,
                                title: Text(
                                  vakit,
                                  style: TextStyle(color: widget.textColor, fontSize: 13.5),
                                ),
                                value: aktif,
                                activeThumbColor: widget.accentColor,
                                onChanged: (val) async {
                                  setState(() => vakitBildirimleri[vakit] = val);
                                  await _anahtarAyariKaydet('vakitBildirim_$vakit', val);
                                  widget.onVakitBildirimDegisti?.call(vakit, val);
                                },
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(Icons.mosque, color: widget.accentColor),
                  title: Text('Dini Gün Hatırlatıcısı', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Yaklaşan kandil ve bayramlarda uyarı göster',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: diniGunHatirlaticiAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => diniGunHatirlaticiAktif = val);
                    await _anahtarAyariKaydet('diniGunHatirlaticiAktif', val);
                    widget.onDiniGunHatirlaticiDegisti?.call(val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(
                    bildirimSesiAktif ? Icons.volume_up : Icons.volume_off,
                    color: widget.accentColor,
                  ),
                  title: Text('Bildirim Sesi', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    bildirimSesiAktif
                        ? 'Vakit uyarılarında ses aktif'
                        : 'Vakit uyarıları sessiz gönderilir',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: bildirimSesiAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => bildirimSesiAktif = val);
                    await _anahtarAyariKaydet('bildirimSesiAktif', val);
                    widget.onBildirimSesiDegisti?.call(val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.music_note, color: widget.accentColor),
                  title: Text('Bildirim Sesi Seçimi', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    bildirimSesiAktif
                        ? 'Aktif: $aktifSesEtiketi'
                        : 'Ses kapalı (seçmek için dokun)',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: widget.textColor.withValues(alpha: 0.5),
                  ),
                  onTap: _bildirimSesiSeciciAc,
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.notifications_none, color: widget.accentColor),
                  title: Text('Test Bildirimi Gönder', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    bildirimSesiAktif
                        ? 'Aktif ses: $aktifSesEtiketi'
                        : 'Mevcut sessiz ayar ile deneme bildirimi gönder',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  trailing: _testBildirimiGonderiliyor
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: widget.accentColor,
                          ),
                        )
                      : null,
                  onTap: _testBildirimiGonderiliyor ? null : _testBildirimiTetikle,
                ),
              ],
            ),
          ),
          _bolumBasligi('Ana Ekran ve Sistem'),
          Container(
            decoration: BoxDecoration(
              color: widget.cardColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(Icons.menu_book, color: widget.accentColor),
                  title: Text('Günün Ayeti Kartı', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Ana sayfada günün ayetini göster',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: gununAyetiAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => gununAyetiAktif = val);
                    await _anahtarAyariKaydet('gununAyetiAktif', val);
                    widget.onGununAyetiDegisti?.call(val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(Icons.timelapse, color: widget.accentColor),
                  title: Text('Vakit Dilimi İlerleme Çubuğu', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Sayaç kartında geçen/kalan dilimi göster',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: vakitBarAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => vakitBarAktif = val);
                    await _anahtarAyariKaydet('vakitBarAktif', val);
                    widget.onVakitBarDegisti?.call(val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                SwitchListTile(
                  secondary: Icon(Icons.calendar_month, color: widget.accentColor),
                  title: Text('Hicri Tarih Göstergesi', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Şehir/tarih satırında Hicri tarihi göster',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  value: hicriAktif,
                  activeThumbColor: widget.accentColor,
                  onChanged: (val) async {
                    setState(() => hicriAktif = val);
                    await _anahtarAyariKaydet('hicriAktif', val);
                    widget.onHicriDegisti?.call(val);
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.restart_alt, color: widget.accentColor),
                  title: Text('İlk Açılış Şehir Ekranını Sıfırla', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Bir sonraki açılışta şehir seçim ekranını göster',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('ilkAcilisSehirSecildi', false);
                    widget.onIlkAcilisiSifirla?.call();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('İlk açılış ekranı sıfırlandı.'),
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: widget.textColor.withValues(alpha: 0.1)),
                ListTile(
                  leading: Icon(Icons.info_outline, color: widget.accentColor),
                  title: Text('Uygulama Bilgisi', style: TextStyle(color: widget.textColor)),
                  subtitle: Text(
                    'Nida: Ezan Vakti • Paket: com.nida.ezanvakti',
                    style: TextStyle(color: widget.textColor.withValues(alpha: 0.65), fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}