import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'firebase_options.dart';

// Аппын эхлэх цэг.
// Firebase service-үүдийг ашиглахын өмнө Firebase-ийг initialize хийж өгнө.
Future<void> main() async {
  // Firebase initialize хийхээс өмнө Flutter binding-ийг бэлэн болгож байна.
  WidgetsFlutterBinding.ensureInitialized();

  // firebase_options.dart файл дахь platform тохиргоогоор Firebase-ийг асаана.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Үндсэн application widget-ийг ажиллуулж байна.
  runApp(const IncomeExpenseApp());
}