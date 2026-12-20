import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

class CamiSiluetKatmani extends StatelessWidget {
  final Color siluetRengi;
  final Color vurguRengi;
  final double opaklik;

  const CamiSiluetKatmani({
    super.key,
    this.siluetRengi = const Color(0xFF132238),
    this.vurguRengi = Colors.amber,
    this.opaklik = 0.85,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CamiVeHilalSuslemePainter(
        siluetRengi: siluetRengi,
        vurguRengi: vurguRengi,
        opaklik: opaklik,
      ),
    );
  }
}

class CamiSuslemeliAcilisEkrani extends StatefulWidget {
  final VoidCallback onTamamlandi;

  const CamiSuslemeliAcilisEkrani({
    super.key,
    required this.onTamamlandi,
  });

  @override
  State<CamiSuslemeliAcilisEkrani> createState() =>
      _CamiSuslemeliAcilisEkraniState();
}

class _CamiSuslemeliAcilisEkraniState extends State<CamiSuslemeliAcilisEkrani>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  Timer? _zamanlayici;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();

    _zamanlayici = Timer(const Duration(milliseconds: 1400), widget.onTamamlandi);
  }

  @override
  void dispose() {
    _zamanlayici?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTamamlandi,
      child: Scaffold(
        backgroundColor: const Color(0xFF090D16),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF060A12),
                Color(0xFF0F172A),
                Color(0xFF062E24),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Stack(
            children: [
              const Positioned.fill(
                child: CamiSiluetKatmani(),
              ),
              SafeArea(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF1E293B).withValues(alpha: 0.75),
                                border: Border.all(
                                  color: Colors.amber.withValues(alpha: 0.7),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.amber.withValues(alpha: 0.18),
                                    blurRadius: 24,
                                    spreadRadius: 3,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.mosque_rounded,
                                size: 54,
                                color: Colors.amber,
                              ),
                            ),
                            const SizedBox(height: 22),
                            const Text(
                              'EZAN VAKTİ',
                              style: TextStyle(
                                color: Colors.amber,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 3.2,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Vakitler • Kıble • Kandiller',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 13.5,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 28),
                            SizedBox(
                              width: 120,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  minHeight: 3,
                                  backgroundColor: Colors.white12,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.amber.withValues(alpha: 0.85),
                                  ),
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
        ),
      ),
    );
  }
}

class _CamiVeHilalSuslemePainter extends CustomPainter {
  final Color siluetRengi;
  final Color vurguRengi;
  final double opaklik;

  const _CamiVeHilalSuslemePainter({
    this.siluetRengi = const Color(0xFF132238),
    this.vurguRengi = Colors.amber,
    this.opaklik = 0.85,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final altinCizgi = Paint()
      ..color = vurguRengi.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final altinDolgu = Paint()
      ..color = vurguRengi.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final siluetDolgu = Paint()
      ..color = siluetRengi.withValues(alpha: opaklik)
      ..style = PaintingStyle.fill;

    final hilalMerkez = Offset(size.width * 0.80, size.height * 0.15);
    canvas.drawCircle(hilalMerkez, 24, altinDolgu);
    canvas.drawArc(
      Rect.fromCircle(center: hilalMerkez, radius: 22),
      -math.pi * 0.75,
      math.pi * 1.35,
      false,
      altinCizgi,
    );

    final yildizNoktalari = [
      Offset(size.width * 0.16, size.height * 0.12),
      Offset(size.width * 0.28, size.height * 0.21),
      Offset(size.width * 0.87, size.height * 0.24),
      Offset(size.width * 0.12, size.height * 0.31),
      Offset(size.width * 0.84, size.height * 0.35),
    ];

    for (final pt in yildizNoktalari) {
      canvas.drawCircle(
        pt,
        2.1,
        Paint()..color = vurguRengi.withValues(alpha: 0.45),
      );
    }

    final kemerYolu = Path()
      ..moveTo(size.width * 0.08, size.height * 0.42)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.04,
        size.width * 0.92,
        size.height * 0.42,
      );
    canvas.drawPath(kemerYolu, altinCizgi);

    final tabanY = size.height;
    final govdeUstY = size.height * 0.84;
    final solX = size.width * 0.18;
    final sagX = size.width * 0.82;

    final camiYolu = Path()
      ..moveTo(0, tabanY)
      ..lineTo(0, govdeUstY + 18)
      ..lineTo(solX - 10, govdeUstY + 18)
      ..lineTo(solX - 6, size.height * 0.67)
      ..lineTo(solX, size.height * 0.63)
      ..lineTo(solX + 6, size.height * 0.67)
      ..lineTo(solX + 10, govdeUstY + 18)
      ..quadraticBezierTo(
        size.width * 0.31,
        size.height * 0.75,
        size.width * 0.39,
        govdeUstY,
      )
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.66,
        size.width * 0.61,
        govdeUstY,
      )
      ..quadraticBezierTo(
        size.width * 0.69,
        size.height * 0.75,
        sagX - 10,
        govdeUstY + 18,
      )
      ..lineTo(sagX - 6, size.height * 0.67)
      ..lineTo(sagX, size.height * 0.63)
      ..lineTo(sagX + 6, size.height * 0.67)
      ..lineTo(sagX + 10, govdeUstY + 18)
      ..lineTo(size.width, govdeUstY + 18)
      ..lineTo(size.width, tabanY)
      ..close();

    canvas.drawPath(camiYolu, siluetDolgu);
    canvas.drawLine(
      Offset(0, tabanY - 1),
      Offset(size.width, tabanY - 1),
      altinCizgi,
    );
  }

  @override
  bool shouldRepaint(covariant _CamiVeHilalSuslemePainter oldDelegate) {
    return oldDelegate.siluetRengi != siluetRengi ||
        oldDelegate.vurguRengi != vurguRengi ||
        oldDelegate.opaklik != opaklik;
  }
}