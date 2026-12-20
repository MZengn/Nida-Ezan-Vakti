import 'package:material_ui/material_ui.dart';
import '../modeller/dini_gun.dart';

typedef RenkListesi = List<Color>;
typedef SehirListesi = List<String>;
typedef SehirKoordinatListesi = List<double>;
typedef DiniGunListesi = List<DiniGun>;
typedef AyetMadde = Map<String, String>;
typedef AyetListesi = List<AyetMadde>;
typedef TemaListesi = List<UygulamaTemaBilgisi>;
typedef EsmaMadde = Map<String, String>;
typedef EsmaListesi = List<EsmaMadde>;
typedef DuaMadde = Map<String, String>;
typedef DuaListesi = List<DuaMadde>;

class UygulamaTemaBilgisi {
  final int index;
  final String ad;
  final String aciklama;
  final Color bg;
  final Color card;
  final Color primary;
  final Color accent;
  final Color text;
  final RenkListesi bannerGradient;
  final Brightness brightness;

  const UygulamaTemaBilgisi({
    required this.index,
    required this.ad,
    required this.aciklama,
    required this.bg,
    required this.card,
    required this.primary,
    required this.accent,
    required this.text,
    required this.bannerGradient,
    this.brightness = Brightness.dark,
  });
}

const TemaListesi uygulamaTemalari = [
  UygulamaTemaBilgisi(
    index: 0,
    ad: 'Safir Gece',
    aciklama: 'Klasik koyu mavi ve altın vurgular',
    bg: Color(0xFF0F172A),
    card: Color(0xFF1E293B),
    primary: Color(0xFF3B82F6),
    accent: Colors.amber,
    text: Colors.white,
    bannerGradient: [Color(0xFF1E40AF), Color(0xFF3B82F6)],
  ),
  UygulamaTemaBilgisi(
    index: 1,
    ad: 'Huzur Yeşili',
    aciklama: 'Derin yeşil ve canlı zümrüt tonları',
    bg: Color(0xFF022C22),
    card: Color(0xFF064E3B),
    primary: Color(0xFF059669),
    accent: Colors.amber,
    text: Colors.white,
    bannerGradient: [Color(0xFF047857), Color(0xFF10B981)],
  ),
  UygulamaTemaBilgisi(
    index: 2,
    ad: 'Koyu Arduvaz',
    aciklama: 'Sade ve yüksek kontrastlı koyu zemin',
    bg: Color(0xFF090D16),
    card: Color(0xFF1E293B),
    primary: Color(0xFF334155),
    accent: Colors.amber,
    text: Colors.white,
    bannerGradient: [Color(0xFF1E293B), Color(0xFF475569)],
  ),
  UygulamaTemaBilgisi(
    index: 3,
    ad: 'Zümrüt & Altın',
    aciklama: 'Klasik camii esintili zümrüt ve sıcak altın',
    bg: Color(0xFF05261F),
    card: Color(0xFF0B3B30),
    primary: Color(0xFFD97706),
    accent: Color(0xFFFBBF24),
    text: Colors.white,
    bannerGradient: [Color(0xFF064E3B), Color(0xFFB45309)],
  ),
  UygulamaTemaBilgisi(
    index: 4,
    ad: 'Gece Yarısı Laciverti',
    aciklama: 'Göz yormayan derin lacivert ve buz mavisi',
    bg: Color(0xFF060B19),
    card: Color(0xFF101C36),
    primary: Color(0xFF38BDF8),
    accent: Color(0xFF7DD3FC),
    text: Colors.white,
    bannerGradient: [Color(0xFF0F2557), Color(0xFF0284C7)],
  ),
  UygulamaTemaBilgisi(
    index: 5,
    ad: 'Çöl & Kum Beji',
    aciklama: 'Sıcak kum, kiremit ve koyu kahve dengesi',
    bg: Color(0xFFF5EFE6),
    card: Color(0xFFFFFFFF),
    primary: Color(0xFFB45309),
    accent: Color(0xFFD97706),
    text: Color(0xFF291D14),
    bannerGradient: [Color(0xFF92400E), Color(0xFFD97706)],
    brightness: Brightness.light,
  ),
  UygulamaTemaBilgisi(
    index: 6,
    ad: 'Kömür & Bakır',
    aciklama: 'Modern koyu antrasit ve sıcak bakır detaylar',
    bg: Color(0xFF121214),
    card: Color(0xFF1F1D20),
    primary: Color(0xFFC26D3A),
    accent: Color(0xFFEA8C55),
    text: Colors.white,
    bannerGradient: [Color(0xFF3B2316), Color(0xFFC26D3A)],
  ),
  UygulamaTemaBilgisi(
    index: 7,
    ad: 'Adaçayı & Krem',
    aciklama: 'Ferah adaçayı yeşili ve yumuşak krem tonları',
    bg: Color(0xFFF2F5F0),
    card: Color(0xFFFFFFFF),
    primary: Color(0xFF3F6251),
    accent: Color(0xFF52796F),
    text: Color(0xFF1B2A23),
    bannerGradient: [Color(0xFF2F5241), Color(0xFF52796F)],
    brightness: Brightness.light,
  ),
];

UygulamaTemaBilgisi temaBilgisiGetir(int index) {
  if (index < 0 || index >= uygulamaTemalari.length) {
    return uygulamaTemalari.first;
  }
  return uygulamaTemalari[index];
}

Map<String, dynamic> temaHaritasiOlustur(int index) {
  final tema = temaBilgisiGetir(index);
  return {
    'bg': tema.bg,
    'primary': tema.primary,
    'card': tema.card,
    'accent': tema.accent,
    'text': tema.text,
    'gradient': tema.bannerGradient,
    'brightness': tema.brightness,
  };
}

String turkceAramaNormalize(String metin) {
  return metin
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .replaceAll('Ş', 'ş')
      .replaceAll('Ğ', 'ğ')
      .replaceAll('Ü', 'ü')
      .replaceAll('Ö', 'ö')
      .replaceAll('Ç', 'ç')
      .toLowerCase();
}

const Map<String, SehirKoordinatListesi> turkiyeSehirKoordinatlari = {
  'Adana': [37.0000, 35.3213],
  'Adıyaman': [37.7648, 38.2786],
  'Afyonkarahisar': [38.7507, 30.5567],
  'Ağrı': [39.7191, 43.0503],
  'Aksaray': [38.3687, 34.0370],
  'Amasya': [40.6499, 35.8353],
  'Ankara': [39.9334, 32.8597],
  'Antalya': [36.8969, 30.7133],
  'Ardahan': [41.1105, 42.7022],
  'Artvin': [41.1828, 41.8183],
  'Aydın': [37.8560, 27.8416],
  'Balıkesir': [39.6484, 27.8826],
  'Bartın': [41.6344, 32.3375],
  'Batman': [37.8812, 41.1351],
  'Bayburt': [40.2552, 40.2249],
  'Bilecik': [40.1426, 29.9793],
  'Bingöl': [38.8854, 40.4966],
  'Bitlis': [38.4006, 42.1095],
  'Bolu': [40.7360, 31.6061],
  'Burdur': [37.7203, 30.2908],
  'Bursa': [40.1885, 29.0610],
  'Çanakkale': [40.1553, 26.4142],
  'Çankırı': [40.6013, 33.6134],
  'Çorum': [40.5506, 34.9556],
  'Denizli': [37.7765, 29.0864],
  'Diyarbakır': [37.9144, 40.2306],
  'Düzce': [40.8438, 31.1565],
  'Edirne': [41.6667, 26.5667],
  'Elazığ': [38.6810, 39.2264],
  'Erzincan': [39.7500, 39.5000],
  'Erzurum': [39.9043, 41.2679],
  'Eskişehir': [39.7767, 30.5206],
  'Gaziantep': [37.0662, 37.3833],
  'Giresun': [40.9128, 38.3895],
  'Gümüşhane': [40.4603, 39.4814],
  'Hakkari': [37.5833, 43.7333],
  'Hatay': [36.4018, 36.3498],
  'Iğdır': [39.9196, 44.0450],
  'Isparta': [37.7648, 30.5566],
  'İstanbul': [41.0082, 28.9784],
  'İzmir': [38.4237, 27.1428],
  'Kahramanmaraş': [37.5753, 36.9228],
  'Karabük': [41.2061, 32.6204],
  'Karaman': [37.1759, 33.2287],
  'Kars': [40.6013, 43.0975],
  'Kastamonu': [41.3887, 33.7827],
  'Kayseri': [38.7312, 35.4787],
  'Kırıkkale': [39.8468, 33.5153],
  'Kırklareli': [41.7333, 27.2167],
  'Kırşehir': [39.1425, 34.1709],
  'Kilis': [36.7184, 37.1212],
  'Kocaeli': [40.8533, 29.8815],
  'Konya': [37.8746, 32.4932],
  'Kütahya': [39.4167, 29.9833],
  'Malatya': [38.3552, 38.3095],
  'Manisa': [38.6191, 27.4289],
  'Mardin': [37.3212, 40.7245],
  'Mersin': [36.8000, 34.6333],
  'Muğla': [37.2153, 28.3636],
  'Muş': [38.9462, 41.7539],
  'Nevşehir': [38.6939, 34.6857],
  'Niğde': [37.9667, 34.6833],
  'Ordu': [40.9839, 37.8764],
  'Osmaniye': [37.0746, 36.2476],
  'Rize': [41.0201, 40.5234],
  'Sakarya': [40.7569, 30.3781],
  'Samsun': [41.2867, 36.3300],
  'Siirt': [37.9333, 41.9500],
  'Sinop': [42.0231, 35.1531],
  'Sivas': [39.7477, 37.0179],
  'Şanlıurfa': [37.1591, 38.7969],
  'Şırnak': [37.4187, 42.4918],
  'Tekirdağ': [40.9781, 27.5117],
  'Tokat': [40.3139, 36.5544],
  'Trabzon': [41.0027, 39.7168],
  'Tunceli': [39.1079, 39.5401],
  'Uşak': [38.6823, 29.4082],
  'Van': [38.4891, 43.4089],
  'Yalova': [40.6500, 29.2667],
  'Yozgat': [39.8181, 34.8147],
  'Zonguldak': [41.4564, 31.7987],
};

final DiniGunListesi varsayilanDiniGunler = [
  DiniGun(ad: 'Regaip Kandili', tarih: DateTime(2026, 12, 10)),
  DiniGun(ad: 'Miraç Kandili', tarih: DateTime(2027, 1, 7)),
  DiniGun(ad: 'Berat Kandili', tarih: DateTime(2027, 1, 24)),
  DiniGun(ad: 'Ramazan-ı Şerif Başlangıcı', tarih: DateTime(2027, 2, 8)),
  DiniGun(ad: 'Kadir Gecesi', tarih: DateTime(2027, 3, 5)),
  DiniGun(ad: 'Ramazan Bayramı (1. Gün)', tarih: DateTime(2027, 3, 10)),
  DiniGun(ad: 'Kurban Bayramı (1. Gün)', tarih: DateTime(2027, 5, 17)),
];

const AyetListesi gununAyetleri = [
  {'ayet': 'Şüphesiz namaz, müminler üzerine vakitleri belirlenmiş bir farzdır.', 'sure': 'Nisâ, 103'},
  {'ayet': 'Beni anın ki, ben de sizi anayım.', 'sure': 'Bakara, 152'},
  {'ayet': 'Sabırla ve namazla yardım dileyin.', 'sure': 'Bakara, 45'},
  {'ayet': 'Göklerin ve yerin mülk Yalnız Allah’ındır. O, dilediğini yaratır.', 'sure': 'Şûra, 49'},
  {'ayet': 'Kim Allah’tan sakınırsa, O kendisine bir çıkış yolu açar.', 'sure': 'Talâk, 2'},
];

const EsmaListesi esmaUlHusnaListesi = [
  {'isim': 'Er-Rahmân', 'anlam': 'Dünyadaki bütün canlılara merhamet eden'},
  {'isim': 'Er-Rahîm', 'anlam': 'Ahirette müminlere özel merhamet eden'},
  {'isim': 'El-Melik', 'anlam': 'Mülkün ve kainatın gerçek sahibi'},
  {'isim': 'El-Kuddûs', 'anlam': 'Her türlü eksiklikten münezzeh ve pak olan'},
  {'isim': 'Es-Selâm', 'anlam': 'Esenlik veren, her türlü tehlikeden koruyan'},
  {'isim': 'El-Mü’min', 'anlam': 'Güven veren, iman nuru bahşeden'},
  {'isim': 'El-Müheymin', 'anlam': 'Her şeyi görüp gözeten, koruyan'},
  {'isim': 'El-Azîz', 'anlam': 'Mutlak galip, izzet ve kudret sahibi'},
  {'isim': 'El-Cebbâr', 'anlam': 'İradesi her şeye hükmünü geçiren, kırıkları onaran'},
  {'isim': 'El-Mütekebbir', 'anlam': 'Büyüklük ve azamette eşi benzeri olmayan'},
  {'isim': 'El-Hâlık', 'anlam': 'Yoktan var eden, her şeyi en güzel şekilde yaratan'},
  {'isim': 'El-Bâri', 'anlam': 'Her şeyi birbirine uyumlu ve kusursuz yaratan'},
  {'isim': 'El-Musavvir', 'anlam': 'Varlıklara şekil ve suret veren'},
  {'isim': 'El-Gaffâr', 'anlam': 'Günahları tekrar tekrar örten ve bağışlayan'},
  {'isim': 'El-Kahhâr', 'anlam': 'Her şeye galip gelen, zorbalıkların önünü kesen'},
  {'isim': 'El-Vehhâb', 'anlam': 'Karşılıksız bol bol nimet veren'},
  {'isim': 'Er-Rezzâk', 'anlam': 'Bütün canlıların rızkını veren'},
  {'isim': 'El-Fettâh', 'anlam': 'Her türlü müşkülü açan, rahmet kapılarını açan'},
  {'isim': 'El-Alîm', 'anlam': 'Gizli açık her şeyi hakkıyla bilen'},
  {'isim': 'El-Gafûr', 'anlam': 'Affı ve mağfireti çok bol olan'},
  {'isim': 'Eş-Şekûr', 'anlam': 'Az amele çok sevap veren'},
  {'isim': 'El-Kerîm', 'anlam': 'Keremi, cömertliği ve ikramı bol olan'},
  {'isim': 'El-Mucîb', 'anlam': 'Dualara icabet eden'},
  {'isim': 'El-Vâsi', 'anlam': 'İlmi, rahmeti ve kudreti her şeyi kuşatan'},
  {'isim': 'El-Hakîm', 'anlam': 'Her işi hikmetli olan'},
  {'isim': 'El-Vedûd', 'anlam': 'İyi kullarını çok seven ve sevilen'},
  {'isim': 'El-Vekîl', 'anlam': 'Kendisine tevekkül edenlerin işlerini en güzel yürüten'},
  {'isim': 'El-Hayy', 'anlam': 'Ezeli ve ebedi diri olan'},
  {'isim': 'El-Kayyûm', 'anlam': 'Kainatı ayakta tutan ve yöneten'},
  {'isim': 'Zü’l-Celâli ve’l-İkrâm', 'anlam': 'Hem celal hem ikram sahibi'},
];

const DuaListesi vakitDualariListesi = [
  {
    'baslik': 'Ezan Sonrası Duası',
    'arapca': 'اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ وَالصَّلَاةِ الْقَائِمَةِ آتِ مُحَمَّداً الْوَسِيلَةَ وَالْفَضِيلَةَ',
    'meal': 'Allah’ım! Ey bu eksiksiz davetin ve kılınacak namazın Rabbi! Muhammed’e (s.a.v.) vesileyi ve fazileti ver.',
  },
  {
    'baslik': 'Namaz Tesbihatı',
    'arapca': 'سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَاللَّهُ أَكْبَرُ',
    'meal': 'Allah’ı tüm eksikliklerden tenzih ederim, hamd Allah’adır, Allah en büyüktür.',
  },
  {
    'baslik': 'Sabah & Akşam Sığınma Duası',
    'arapca': 'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْماً نَافِعاً وَرِزْقاً طَيِّباً وَعَمَلاً مُتَقَبَّلاً',
    'meal': 'Allah’ım! Senden faydalı ilim, helal ve hoş rızık ve kabul olunmuş amel dilerim.',
  },
  {
    'baslik': 'İftar & Bereket Duası',
    'arapca': 'اللَّهُمَّ لَكَ صُمْتُ وَبِكَ آمَنْتُ وَعَلَيْكَ تَوَكَّلْتُ',
    'meal': 'Allah’ım! Senin rızan için oruç tuttum, sana iman ettim ve sana tevekkül ettim.',
  },
];