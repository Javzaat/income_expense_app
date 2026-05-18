import 'package:flutter/material.dart';

import 'screens/splash_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/pending_bills_screen.dart';
import 'screens/connect_card_screen.dart';
import 'screens/connect_wallet_screen.dart';
import 'screens/add_expense_screen.dart';
import 'screens/bill_details_screen.dart';
import 'screens/bill_payment_screen.dart';
import 'screens/bill_success_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/notifications_screen.dart';

// Аппын үндсэн widget.
// MaterialApp, theme болон screen-үүдийн route-ийг энд нэг дор тохируулж байна.
class IncomeExpenseApp extends StatelessWidget {
  const IncomeExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Debug banner-ийг нууж app-ийг цэвэр харагдуулна.
      debugShowCheckedModeBanner: false,

      // Application-ийн нэрийг тохируулж байна.
      title: 'Income Expense App',

      // Аппын ерөнхий өнгө болон Material 3 style-ийг тохируулж байна.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4D9791),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
      ),

      // Апп асахад хамгийн эхэнд SplashScreen дуудагдана.
      initialRoute: SplashScreen.routeName,

      // Named route-уудыг бүртгэж байна.
      // Screen хооронд шилжихдээ Navigator.pushNamed() функцыг ашиглана.
      routes: {
        // Эхлэл болон authentication flow-ийн screen-үүд.
        SplashScreen.routeName: (context) => const SplashScreen(),
        OnboardingScreen.routeName: (context) => const OnboardingScreen(),
        RegisterScreen.routeName: (context) => const RegisterScreen(),
        LoginScreen.routeName: (context) => const LoginScreen(),

        // Үндсэн home, wallet болон pending bills screen-үүд.
        HomeScreen.routeName: (context) => const HomeScreen(),
        WalletScreen.routeName: (context) => const WalletScreen(),
        PendingBillsScreen.routeName: (context) => const PendingBillsScreen(),

        // Карт холбох, wallet account сонгох, bill нэмэх screen-үүд.
        ConnectCardScreen.routeName: (context) => const ConnectCardScreen(),
        ConnectWalletScreen.routeName: (context) => const ConnectWalletScreen(),
        AddExpenseScreen.routeName: (context) => const AddExpenseScreen(),

        // Bill төлөх process-ийн screen-үүд.
        BillDetailsScreen.routeName: (context) => const BillDetailsScreen(),
        BillPaymentScreen.routeName: (context) => const BillPaymentScreen(),
        BillSuccessScreen.routeName: (context) => const BillSuccessScreen(),

        // Доод navigation bar-аас очих нэмэлт screen-үүд.
        StatisticsScreen.routeName: (context) => const StatisticsScreen(),
        ProfileScreen.routeName: (context) => const ProfileScreen(),
        NotificationsScreen.routeName: (context) => const NotificationsScreen(),
      },
    );
  }
}