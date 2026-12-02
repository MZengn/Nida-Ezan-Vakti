import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import '../servisler/vakit_servisi.dart';

void kiblePusulasiAc({
  required BuildContext context,
  required String aktifSehir,
  required Color bgColor,
  required Color cardColor,
  required Color textColor,
  required Color accentColor,
}) {
  bool yatayUyariGosterildi = false;
  final double kibleHedefAci = VakitServisi.kibleAcisiHesapla(aktifSehir);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: cardColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          if (!yatayUyariGosterildi) {
            yatayUyariGosterildi = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: bgColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: accentColor.withOpacity(0.5)),
                  ),
                  duration: const Duration(seconds: 4),
                  content: Row(
                    children: [
                      Icon(Icons.screen_rotation, color: accentColor, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$aktifSehir kıble açısı (${kibleHedefAci.toStringAsFixed(1)}°) otomatik ayarlandı. Telefonu yatay tutun.',
                          style: TextStyle(color: textColor, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            });
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: textColor.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 36),
                    Expanded(
                      child: Text(
                        'Kıble Pusulası • $aktifSehir',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.help_outline, color: accentColor, size: 22),
                      tooltip: 'Yatay tutuş ve kalibrasyon ipuçları',
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (dCtx) => AlertDialog(
                            backgroundColor: cardColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            title: Row(
                              children: [
                                Icon(Icons.screen_rotation, color: accentColor, size: 22),
                                const SizedBox(width: 8),
                                Text(
                                  'Doğru Kıble İpuçları',
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '• $aktifSehir için otomatik kıble açısı: ${kibleHedefAci.toStringAsFixed(1)}°',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: accentColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '• Telefonu yere paralel (yatay) ve düz bir şekilde tutun.',
                                  style: TextStyle(fontSize: 13, color: textColor),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '• Cami simgesi üstteki yön okunun tam altına gelene kadar telefonu yavaşça çevirin.',
                                  style: TextStyle(fontSize: 13, color: textColor),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '• Mıknatıslı kılıf ve metal yüzeylerden uzak durun; gerekirse telefonu havada 8 çizin.',
                                  style: TextStyle(fontSize: 13, color: textColor),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx),
                                child: Text(
                                  'Anladım',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Text(
                  'Otomatik Kıble Açısı: ${kibleHedefAci.toStringAsFixed(1)}° ($aktifSehir)',
                  style: TextStyle(
                    color: textColor.withOpacity(0.72),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: bgColor.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accentColor.withOpacity(0.35)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.stay_current_landscape, color: accentColor, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Telefonu yatay tutun ve cami simgesini üstteki yön okuyla buluşturun.',
                          style: TextStyle(color: textColor.withOpacity(0.75), fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                kIsWeb
                    ? Container(
                        width: 230,
                        height: 230,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: bgColor,
                          border: Border.all(color: accentColor.withOpacity(0.45), width: 2),
                        ),
                        child: Text(
                          'Pusula sensörü tarayıcıda desteklenmez. Mobil cihazda kullanın.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: textColor.withOpacity(0.75), fontSize: 12.5),
                        ),
                      )
                    : StreamBuilder<CompassEvent>(
                        stream: FlutterCompass.events,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Pusula sensörü okunamadı.',
                                style: TextStyle(color: Colors.redAccent),
                              ),
                            );
                          }

                          if (!snapshot.hasData || snapshot.data?.heading == null) {
                            return Padding(
                              padding: const EdgeInsets.all(28),
                              child: CircularProgressIndicator(color: accentColor),
                            );
                          }

                          final double cihazYonu = snapshot.data!.heading!;
                          final double normalizeCihaz = (cihazYonu + 360.0) % 360.0;
                          final double camiKonumDerece =
                              (kibleHedefAci - normalizeCihaz + 360.0) % 360.0;
                          final double kibleyeKalanFark =
                              ((camiKonumDerece + 180.0) % 360.0) - 180.0;
                          final bool kibleHizali = kibleyeKalanFark.abs() <= 5.0;
                          const double halkaYaricapi = 86.0;

                          return Column(
                            children: [
                              Container(
                                width: 235,
                                height: 235,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: bgColor,
                                  border: Border.all(
                                    color: kibleHizali
                                        ? Colors.greenAccent
                                        : accentColor.withOpacity(0.55),
                                    width: kibleHizali ? 3 : 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (kibleHizali ? Colors.greenAccent : accentColor)
                                          .withOpacity(0.2),
                                      blurRadius: 16,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned(
                                      top: 6,
                                      child: Icon(
                                        Icons.arrow_drop_up,
                                        color: kibleHizali
                                            ? Colors.greenAccent
                                            : textColor.withOpacity(0.75),
                                        size: 32,
                                      ),
                                    ),
                                    Transform.rotate(
                                      angle: camiKonumDerece * math.pi / 180.0,
                                      child: Transform.translate(
                                        offset: const Offset(0, -halkaYaricapi),
                                        child: Transform.rotate(
                                          angle: -(camiKonumDerece * math.pi / 180.0),
                                          child: Container(
                                            padding: const EdgeInsets.all(7),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: kibleHizali
                                                  ? Colors.greenAccent.withOpacity(0.24)
                                                  : accentColor.withOpacity(0.20),
                                              border: Border.all(
                                                color: kibleHizali
                                                    ? Colors.greenAccent
                                                    : accentColor,
                                                width: 1.6,
                                              ),
                                            ),
                                            child: Icon(
                                              Icons.mosque,
                                              color: kibleHizali
                                                  ? Colors.greenAccent
                                                  : accentColor,
                                              size: 24,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.navigation,
                                          color: kibleHizali
                                              ? Colors.greenAccent
                                              : accentColor,
                                          size: 46,
                                        ),
                                        Text(
                                          '${normalizeCihaz.toStringAsFixed(0)}°',
                                          style: TextStyle(
                                            color: kibleHizali
                                                ? Colors.greenAccent
                                                : textColor.withOpacity(0.75),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              if (kibleHizali)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.greenAccent.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.greenAccent,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: Colors.greenAccent,
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Doğru Kıble',
                                        style: TextStyle(
                                          color: Colors.greenAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Text(
                                  'Camiyi üstteki okla hizalayın • Fark: ${kibleyeKalanFark.abs().toStringAsFixed(0)}°',
                                  style: TextStyle(
                                    color: accentColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
              ],
            ),
          );
        },
      );
    },
  );
}