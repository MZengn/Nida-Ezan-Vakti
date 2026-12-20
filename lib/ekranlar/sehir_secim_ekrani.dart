import 'package:flutter/material.dart';
import '../servisler/vakit_servisi.dart';
import '../veriler/uygulama_verileri.dart';

class IlkAcilisSehirEkrani extends StatefulWidget {
  final Future<void> Function(String sehir) onSehirSecildi;

  const IlkAcilisSehirEkrani({
    super.key,
    required this.onSehirSecildi,
  });

  @override
  State<IlkAcilisSehirEkrani> createState() => _IlkAcilisSehirEkraniState();
}

class _IlkAcilisSehirEkraniState extends State<IlkAcilisSehirEkrani> {
  final SehirListesi _sehirler = turkiyeSehirKoordinatlari.keys.toList()..sort();
  String _aramaMetni = '';
  String _seciliSehir = 'Elazığ';
  bool _konumAraniyor = false;
  bool _gecisYapiliyor = false;
  String? _konumBilgisi =
      'Listeden il seçebilir veya Mevcut Konumu Ekle ile konum alabilirsin.';

  Future<void> _otomatikKonumDene() async {
    setState(() {
      _konumAraniyor = true;
      _konumBilgisi = null;
    });

    final bulunanSehir = await VakitServisi.cihazKonumundanSehirBul();
    if (!mounted) return;

    setState(() {
      _konumAraniyor = false;
      if (bulunanSehir != null) {
        _seciliSehir = bulunanSehir;
        _konumBilgisi = 'Konumdan bulundu: $bulunanSehir';
      } else {
        _konumBilgisi = 'Konum alınamadı; seçili il: $_seciliSehir';
      }
    });
  }

  Future<void> _mevcutKonumuEkle() async {
    if (_gecisYapiliyor) return;
    setState(() => _konumAraniyor = true);

    final bulunanSehir = await VakitServisi.cihazKonumundanSehirBul();
    if (!mounted) return;

    setState(() => _konumAraniyor = false);

    if (bulunanSehir != null) {
      setState(() {
        _seciliSehir = bulunanSehir;
        _konumBilgisi = 'Mevcut konum eklendi: $bulunanSehir';
      });
      await _seciliSehirleDevamEt(bulunanSehir);
    } else {
      setState(() {
        _konumBilgisi = 'Konum alınamadı; seçili il: $_seciliSehir';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Mevcut konum bulunamadı. Listeden seçtiğin ille devam edebilirsin.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _seciliSehirleDevamEt(String sehir) async {
    if (_gecisYapiliyor) return;
    setState(() {
      _gecisYapiliyor = true;
      _seciliSehir = sehir;
    });
    await widget.onSehirSecildi(sehir);
  }

  @override
  Widget build(BuildContext context) {
    final normalizeArama = turkceAramaNormalize(_aramaMetni);
    final filtreli = _sehirler
        .where((s) => turkceAramaNormalize(s).contains(normalizeArama))
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFF090D16),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.location_on_rounded, color: Colors.amber, size: 28),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hoş Geldiniz',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Namaz vakitleri ve kıble açısının doğru hesaplanması için şehrini seç.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
                ),
                child: Row(
                  children: [
                    _konumAraniyor
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.amber,
                            ),
                          )
                        : const Icon(Icons.my_location, color: Colors.amber, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _konumAraniyor
                            ? 'Cihaz konumundan il tespit ediliyor...'
                            : (_konumBilgisi ?? 'Seçili İl: $_seciliSehir'),
                        style: const TextStyle(color: Colors.white, fontSize: 12.5),
                      ),
                    ),
                    TextButton(
                      onPressed: _konumAraniyor || _gecisYapiliyor ? null : _otomatikKonumDene,
                      child: const Text(
                        'Yenile',
                        style: TextStyle(color: Colors.amber, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'İl ara (örn. İstanbul, Elazığ, Mardin)...',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  prefixIcon: const Icon(Icons.search, color: Colors.amber),
                  filled: true,
                  fillColor: const Color(0xFF1E293B),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (val) => setState(() => _aramaMetni = val),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: ListView.separated(
                    itemCount: filtreli.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, color: Colors.white10),
                    itemBuilder: (context, index) {
                      final il = filtreli[index];
                      final seciliMi = il == _seciliSehir;
                      return ListTile(
                        dense: true,
                        title: Text(
                          il,
                          style: TextStyle(
                            color: seciliMi ? Colors.amber : Colors.white,
                            fontWeight: seciliMi ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        trailing: seciliMi
                            ? const Icon(Icons.check_circle, color: Colors.amber, size: 20)
                            : null,
                        onTap: () => setState(() => _seciliSehir = il),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.amber,
                    side: BorderSide(color: Colors.amber.withValues(alpha: 0.75)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _gecisYapiliyor ? null : _mevcutKonumuEkle,
                  icon: const Icon(Icons.my_location, size: 18),
                  label: const Text(
                    'Mevcut Konumu Ekle',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _gecisYapiliyor ? null : () => _seciliSehirleDevamEt(_seciliSehir),
                  child: Text(
                    '$_seciliSehir ile Devam Et',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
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