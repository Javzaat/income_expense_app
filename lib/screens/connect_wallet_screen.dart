import 'package:flutter/material.dart';

import 'connect_card_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// ConnectWalletScreen нь wallet-тэй банкны account эсвэл online account холбох UI дэлгэц.
//
// Энэ screen одоогоор demo UI байдлаар ажиллаж байна:
// 1. "Картууд" tab дээр дарвал ConnectCardScreen рүү шилжинэ.
// 2. "Аккаунт" tab active харагдана.
// 3. Bank Link, Microdeposits, Paypal гэсэн account холбох сонголтууд харагдана.
// 4. "ДАРААХ" button дарахад WalletScreen рүү буцна.
//
// Гол payment logic нь ConnectCardScreen болон FirebaseService дээр хийгдэж байгаа.
// Энэ screen нь account холбох хэсгийн UI болон navigation-ийг бүрдүүлж байна.
class ConnectWalletScreen extends StatelessWidget {
  static const String routeName = '/connect_wallet';

  const ConnectWalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar болон device-ийн ирмэгтэй давхцахаас хамгаална.
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  // Дээд талын gradient header background.
                  Container(
                    height: 230,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF3FA39E),
                          Color(0xFF2F8B85),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),

                  // Header дээрх decorative circle.
                  Positioned(
                    top: -45,
                    left: 70,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withOpacity(0.07),
                          width: 18,
                        ),
                      ),
                    ),
                  ),

                  // Header-ийн зүүн талын бүдэг circle decoration.
                  Positioned(
                    top: 70,
                    left: -50,
                    child: Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                  ),

                  // Header-ийн top row.
                  // Буцах button, title, notification icon байрлаж байна.
                  Positioned(
                    top: 28,
                    left: 18,
                    right: 18,
                    child: Row(
                      children: [
                        // Өмнөх screen рүү буцах button.
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),

                        const Expanded(
                          child: Center(
                            child: Text(
                              'Түрийвчтэй холбох',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),

                        // Notification icon дээр дарахад NotificationsScreen рүү шилжинэ.
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              NotificationsScreen.routeName,
                            );
                          },
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 27,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Доод талын цагаан panel.
                  Positioned(
                    top: 170,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(24, 30, 24, 0),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Card / Account tab.
                          // Энэ screen дээр Account tab active байна.
                          Container(
                            height: 48,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F3F3),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                // "Картууд" tab дээр дарахад ConnectCardScreen рүү шилжинэ.
                                // Энэ нь card top up screen рүү буцах navigation юм.
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {
                                      Navigator.pushReplacementNamed(
                                        context,
                                        ConnectCardScreen.routeName,
                                      );
                                    },
                                    child: Container(
                                      height: double.infinity,
                                      alignment: Alignment.center,
                                      child: const Text(
                                        'Картууд',
                                        style: TextStyle(
                                          color: Color(0xFF777777),
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Одоогийн screen account tab тул active style-тай харагдана.
                                Expanded(
                                  child: Container(
                                    height: double.infinity,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(22),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.04),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Text(
                                      'Аккаунт',
                                      style: TextStyle(
                                        color: Color(0xFF666666),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 42),

                          // Bank Link option.
                          // isSelected true тул check icon гарч, active card шиг харагдана.
                          const _WalletOptionCard(
                            icon: Icons.account_balance_rounded,
                            title: 'Bank Link',
                            subtitle:
                            'Connect your bank\naccount to deposit & fund',
                            isSelected: true,
                          ),

                          const SizedBox(height: 16),

                          // Microdeposits option.
                          // Одоогоор UI demo сонголт тул дарахад тусдаа action байхгүй.
                          const _WalletOptionCard(
                            icon: Icons.attach_money_rounded,
                            title: 'Microdeposits',
                            subtitle: 'Connect bank in 5-7 days',
                            isSelected: false,
                          ),

                          const SizedBox(height: 16),

                          // Paypal option.
                          // Одоогоор UI demo сонголт байдлаар харагдана.
                          const _WalletOptionCard(
                            icon: Icons.paypal_rounded,
                            title: 'Paypal',
                            subtitle: 'Connect your paypal account',
                            isSelected: false,
                          ),

                          const Spacer(),

                          // "ДАРААХ" button.
                          // Account холбох хэсгийг дууссан гэж үзээд WalletScreen рүү буцаана.
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pushReplacementNamed(
                                  context,
                                  WalletScreen.routeName,
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xFF4D9791),
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32),
                                ),
                                foregroundColor: const Color(0xFF4D9791),
                              ),
                              child: const Text(
                                'ДАРААХ',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 26),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Доод navigation bar.
            // Энэ screen wallet flow-д хамаарах тул wallet icon active өнгөтэй байна.
            Container(
              height: 78,
              color: Colors.white,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // HomeScreen рүү шилжинэ.
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacementNamed(
                        context,
                        HomeScreen.routeName,
                      );
                    },
                    child: Icon(
                      Icons.home_outlined,
                      color: Colors.grey.shade400,
                      size: 34,
                    ),
                  ),

                  // StatisticsScreen рүү шилжинэ.
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacementNamed(
                        context,
                        StatisticsScreen.routeName,
                      );
                    },
                    child: Icon(
                      Icons.bar_chart_rounded,
                      color: Colors.grey.shade400,
                      size: 34,
                    ),
                  ),

                  // WalletScreen рүү шилжинэ.
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacementNamed(
                        context,
                        WalletScreen.routeName,
                      );
                    },
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Color(0xFF4D9791),
                      size: 34,
                    ),
                  ),

                  // ProfileScreen рүү шилжинэ.
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacementNamed(
                        context,
                        ProfileScreen.routeName,
                      );
                    },
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: Colors.grey.shade400,
                      size: 34,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Wallet/account холбох сонголтын reusable card.
// Bank Link, Microdeposits, Paypal зэрэг option-ууд ижил layout-тай тул тусад нь widget болгосон.
class _WalletOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;

  const _WalletOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 102,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        // Сонгогдсон option ногоондуу background-тай.
        color: isSelected ? const Color(0xFFEAF4F3) : const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          // Зүүн талын option icon.
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Icon(
              icon,
              color: isSelected ? const Color(0xFF4D9791) : Colors.grey,
              size: 34,
            ),
          ),

          const SizedBox(width: 16),

          // Option title болон subtitle.
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFF4D9791)
                        : const Color(0xFF777777),
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFF4D9791)
                        : const Color(0xFF888888),
                    fontSize: 13,
                    height: 1.25,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Сонгогдсон option дээр check icon харуулна.
          if (isSelected)
            const CircleAvatar(
              radius: 14,
              backgroundColor: Color(0xFF4D9791),
              child: Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
        ],
      ),
    );
  }
}