import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _navigationTimer;
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _navigationTimer = Timer(const Duration(milliseconds: 3800), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF07172D), Color(0xFF0A2B4B), Color(0xFF061426)],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _ArchitecturePainter()),
              _SplashContent(),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 150,
                child: CustomPaint(painter: _WavePainter()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 174,
                    height: 174,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(38),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF6FE6F2), Color(0xFF167FAD), Color(0xFF0A416F)],
                      ),
                      boxShadow: [
                        BoxShadow(color: Color(0x6635C7E4), blurRadius: 38, spreadRadius: 2),
                        BoxShadow(color: Colors.black45, blurRadius: 24, offset: Offset(0, 15)),
                      ],
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF09233D),
                        borderRadius: BorderRadius.circular(31),
                        border: Border.all(color: const Color(0xFFB7F5F8).withOpacity(.65), width: 1.2),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: CustomPaint(painter: _LogoGridPainter()),
                            ),
                          ),
                          const Positioned(
                            top: 18,
                            left: 0,
                            right: 0,
                            height: 28,
                            child: CustomPaint(painter: _MonogramRoofPainter()),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(top: 19),
                            child: Row(
                              textDirection: TextDirection.ltr,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text('I', style: TextStyle(fontSize: 78, height: .98, fontWeight: FontWeight.w900, color: Color(0xFF5AD6E8), letterSpacing: -3)),
                                Text('S', style: TextStyle(fontSize: 78, height: .98, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -3)),
                              ],
                            ),
                          ),
                          const Positioned(
                            bottom: 17,
                            child: Text('IRAN SAGHF', style: TextStyle(color: Color(0xFFBFEFF4), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 2.8)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  const Text(
                    'ایران سقف',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 34,
                      height: 1.4,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: [Shadow(color: Color(0x8838C9E6), blurRadius: 22)],
                    ),
                  ),
                  const SizedBox(height: 9),
                  Container(
                    width: 76,
                    height: 3,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: const LinearGradient(colors: [Color(0xFF39BFD9), Color(0xFFB7F3F4)]),
                    ),
                  ),
                  const SizedBox(height: 17),
                  const Text(
                    'متخصص در فروش کناف و سقف کاذب',
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFFD8EAF3), fontSize: 15, fontWeight: FontWeight.w500, letterSpacing: .1),
                  ),
                  const SizedBox(height: 52),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 2.2, valueColor: AlwaysStoppedAnimation(Color(0xFF61D8E8))),
                  ),
                  const SizedBox(height: 13),
                  const Text('در حال آماده‌سازی...', style: TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFF9AB8CC), fontSize: 11)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MonogramRoofPainter extends CustomPainter {
  const _MonogramRoofPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final roof = Paint()
      ..color = const Color(0xFF70DCEB)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * .27, size.height * .72)
      ..lineTo(size.width * .50, size.height * .20)
      ..lineTo(size.width * .73, size.height * .72);
    canvas.drawPath(path, roof);
    canvas.drawLine(Offset(size.width * .37, size.height * .60), Offset(size.width * .63, size.height * .60), Paint()
      ..color = const Color(0xFFB7F5F8).withOpacity(.75)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ArchitecturePainter extends CustomPainter {
  const _ArchitecturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0x3338BBD7), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width * .78, size.height * .17), radius: size.width * .8));
    canvas.drawRect(Offset.zero & size, glow);

    final line = Paint()
      ..color = const Color(0xFF8BDCE8).withOpacity(.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..moveTo(-size.width * .12, size.height * .24)
      ..lineTo(size.width * .50, size.height * .04)
      ..lineTo(size.width * 1.12, size.height * .23)
      ..moveTo(-size.width * .12, size.height * .29)
      ..lineTo(size.width * .50, size.height * .09)
      ..lineTo(size.width * 1.12, size.height * .28)
      ..moveTo(size.width * .12, 0)
      ..lineTo(size.width * .50, size.height * .17)
      ..lineTo(size.width * .88, 0);
    canvas.drawPath(path, line);

    final beam = Paint()
      ..color = const Color(0xFF48BFD6).withOpacity(.08)
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-20, size.height * .31), Offset(size.width * .38, size.height * .17), beam);
    canvas.drawLine(Offset(size.width * .62, size.height * .17), Offset(size.width + 20, size.height * .31), beam);

    final dots = Paint()..color = const Color(0xFF9AEAF0).withOpacity(.25);
    for (var i = 0; i < 22; i++) {
      final x = (i * 73.0) % size.width;
      final y = (i * 131.0) % size.height;
      canvas.drawCircle(Offset(x, y), i % 4 == 0 ? 1.7 : 1, dots);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LogoGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF5DD6E6).withOpacity(.09)
      ..strokeWidth = 1;
    for (var i = -size.height; i < size.width + size.height; i += 22) {
      canvas.drawLine(Offset(i.toDouble(), 0), Offset(i - size.height, size.height), p);
    }
    final glow = Paint()
      ..shader = RadialGradient(colors: [const Color(0x3346C7DF), Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: size.width * .7));
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WavePainter extends CustomPainter {
  const _WavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * .48)
      ..cubicTo(size.width * .27, size.height * .10, size.width * .68, size.height * .88, size.width, size.height * .30)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x4437B8D2), Color(0xCC061A31)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);

    final edge = Path()
      ..moveTo(0, size.height * .48)
      ..cubicTo(size.width * .27, size.height * .10, size.width * .68, size.height * .88, size.width, size.height * .30);
    canvas.drawPath(edge, Paint()
      ..color = const Color(0xFF65D5E4).withOpacity(.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
