import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'register_screen.dart';

// Splash screen-ийн дараа харагдах onboarding дэлгэц.
// Энэ дэлгэц хэрэглэгчид app-ийн санааг товч харуулаад,
// шинэ хэрэглэгч бол Register screen рүү, өмнө бүртгэлтэй бол Login screen рүү оруулна.
class OnboardingScreen extends StatelessWidget {
  static const String routeName = '/onboarding';

  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea ашиглаж status bar, notch зэрэг хэсэгтэй давхцахаас хамгаалж байна.
      body: SafeArea(
        child: Column(
          children: [
            // Дээд хэсэгт onboarding illustration болон decoration байрлана.
            // flex: 7 гэж өгсөн тул дэлгэцийн ихэнх хэсгийг зураг эзэлнэ.
            Expanded(
              flex: 7,
              child: Container(
                width: double.infinity,
                color: const Color(0xFFDDE6E7),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Background дээрх цагаан тойрог шугамуудыг CustomPainter-аар зурж байна.
                    // Энэ нь image asset ашиглахгүйгээр энгийн decoration хийх арга.
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CirclePainter(),
                      ),
                    ),

                    // Зүүн дээд талд харагдах coin icon.
                    // Орлого, мөнгөний санааг илэрхийлэх жижиг decorative image.
                    Positioned(
                      top: 80,
                      left: 52,
                      child: Image.asset(
                        'assets/images/coin_icon.png',
                        width: 86,
                        height: 86,
                        fit: BoxFit.contain,
                      ),
                    ),

                    // Баруун талд харагдах chart icon.
                    // App-ийн орлого, зарлага хянах санааг илэрхийлж байна.
                    Positioned(
                      top: 142,
                      right: 55,
                      child: Image.asset(
                        'assets/images/chart_icon.png',
                        width: 74,
                        height: 74,
                        fit: BoxFit.contain,
                      ),
                    ),

                    // Гол onboarding image.
                    // Align ашиглаж зургийг доод төв хэсэгт байрлуулсан.
                    Positioned(
                      top: 70,
                      left: 0,
                      right: 0,
                      bottom: -8,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Image.asset(
                          'assets/images/onboarding_man.png',
                          height: 560,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Доод хэсэгт title, эхлэх button, login link байрлана.
            // flex: 4 тул зурагтай хэсгээс бага зай эзэлнэ.
            Expanded(
              flex: 4,
              child: Container(
                width: double.infinity,
                color: const Color(0xFFF7F7F7),
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 18,
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 26),

                    // App-ийн үндсэн уриа текст.
                    // Хэрэглэгч app-ийн зорилгыг эхний дэлгэц дээрээс ойлгохоор байрлуулсан.
                    const Text(
                      'Ухаалаг Зарцуулж\nИлүү Хэмнэе',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF4C8E8A),
                        height: 1.1,
                        shadows: [
                          Shadow(
                            color: Color(0x22000000),
                            offset: Offset(0, 2),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 46),

                    // Register screen рүү оруулах үндсэн button.
                    // DecoratedBox ашиглаж gradient болон shadow өгсөн.
                    SizedBox(
                      width: double.infinity,
                      height: 64,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(36),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF76C2B8),
                              Color(0xFF4F9A95),
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF72C5BC).withOpacity(0.55),
                              blurRadius: 42,
                              spreadRadius: 8,
                              offset: const Offset(0, 22),
                            ),
                            BoxShadow(
                              color: const Color(0xFF4A9791).withOpacity(0.22),
                              blurRadius: 16,
                              spreadRadius: 2,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),

                        // ElevatedButton-ийн background-ийг transparent болгож,
                        // гаднах DecoratedBox-ийн gradient-ийг харагдуулж байна.
                        child: ElevatedButton(
                          onPressed: () {
                            // Эхлэх товч дарахад RegisterScreen route-ийг дуудаж байна.
                            Navigator.pushNamed(
                              context,
                              RegisterScreen.routeName,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(36),
                            ),
                          ),
                          child: const Text(
                            'Эхлэх',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Өмнө нь account үүсгэсэн хэрэглэгч Login screen рүү орох хэсэг.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Хэрэглэгчийн Эрх Бий Юу? ',
                          style: TextStyle(
                            fontSize: 15,
                            color: Color(0xFF7A8585),
                          ),
                        ),

                        // Нэвтрэх text дээр дарахад LoginScreen route-ийг дуудаж байна.
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              LoginScreen.routeName,
                            );
                          },
                          child: const Text(
                            'Нэвтрэх',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4D9791),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Onboarding screen-ийн background дээрх тойрог decoration-ийг зурдаг painter.
// Энэ class зөвхөн visual decoration-д ашиглагдана.
class _CirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Тойрог шугамын өнгө, stroke style, өргөнийг тохируулж байна.
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Том тойрог.
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.12),
      size.width * 0.72,
      paint,
    );

    // Дунд хэмжээтэй тойрог.
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.19),
      size.width * 0.50,
      paint,
    );

    // Жижиг тойрог.
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.27),
      size.width * 0.32,
      paint,
    );
  }

  // Decoration өөрчлөгдөхгүй тул repaint хийх шаардлагагүй.
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}