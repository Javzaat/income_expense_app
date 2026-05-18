import 'dart:async';

import 'package:flutter/material.dart';

import 'onboarding_screen.dart';

// SplashScreen нь app нээгдэхэд хамгийн эхэнд харагдах дэлгэц.
// Энд богино хугацаанд welcome text харуулаад дараагийн OnboardingScreen рүү шилжүүлнэ.
class SplashScreen extends StatefulWidget {
  static const String routeName = '/splash';

  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    // Timer функцыг ашиглаж splash screen-ийг 1 секунд харуулж байна.
    // 1 секундийн дараа хэрэглэгчийг OnboardingScreen рүү автоматаар шилжүүлнэ.
    Timer(const Duration(seconds: 1), () {
      // Энэ screen хаагдсан эсэхийг шалгаж байна.
      // Хэрвээ screen аль хэдийн устсан байвал context ашиглаж navigation хийхгүй.
      if (!mounted) return;

      // pushReplacementNamed нь одоогийн SplashScreen-ийг navigation stack-аас сольж,
      // оронд нь OnboardingScreen-ийг нээж байна.
      // Ингэснээр хэрэглэгч back дарахад splash screen рүү буцахгүй.
      Navigator.pushReplacementNamed(
        context,
        OnboardingScreen.routeName,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // Container дэлгэцийн бүх өргөн, өндрийг эзэлнэ.
        width: double.infinity,
        height: double.infinity,

        // Splash screen-ийн үндсэн background өнгө.
        color: const Color(0xFF63C7C7),

        // Welcome text-ийг дэлгэцийн голд байрлуулж байна.
        child: const Center(
          child: Text(
            'Сайн уу?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 60,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}