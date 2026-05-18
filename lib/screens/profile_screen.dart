import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// ProfileScreen нь одоогийн login хийсэн хэрэглэгчийн мэдээллийг харуулах дэлгэц.
//
// Энэ screen дээр:
// 1. Хэрэглэгчийн нэр
// 2. Имэйл хаяг
// 3. Wallet balance
// 4. Firebase Authentication UID
// 5. Logout button
// харагдана.
//
// Хэрэглэгчийн үндсэн authentication мэдээллийг FirebaseAuth-аас авна.
// Харин name, email, balance зэрэг profile мэдээллийг Firestore users/{uid} document-оос realtime уншина.
class ProfileScreen extends StatelessWidget {
  static const String routeName = '/profile';

  const ProfileScreen({super.key});

  // Мөнгөн дүнг UI дээр нэг format-тай харуулах method.
  // Жишээ: 120 -> "$ 120.00"
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  // Logout хийх method.
  //
  // FirebaseAuth.instance.signOut() дуудагдсанаар одоогийн хэрэглэгчийн session дуусна.
  // Дараа нь LoginScreen рүү шилжүүлж, өмнөх screen-үүдийг navigation stack-аас цэвэрлэнэ.
  Future<void> _logout(BuildContext context) async {
    // Firebase Authentication-оос logout хийж байна.
    await FirebaseAuth.instance.signOut();

    // Async ажиллагааны дараа context ашиглахаас өмнө screen одоо ч идэвхтэй эсэхийг шалгана.
    if (!context.mounted) return;

    // LoginScreen рүү шилжээд өмнөх бүх route-уудыг устгаж байна.
    // Ингэснээр logout хийсний дараа back дараад HomeScreen рүү буцах боломжгүй болно.
    Navigator.pushNamedAndRemoveUntil(
      context,
      LoginScreen.routeName,
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Firebase Authentication дээр одоогоор login хийсэн хэрэглэгч.
    // Эндээс uid, email, displayName зэрэг authentication мэдээлэл авах боломжтой.
    final authUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar болон device-ийн ирмэгтэй давхцахаас хамгаална.
      body: SafeArea(
        // Firestore users/{uid} document-ийг realtime уншиж байна.
        // Profile data өөрчлөгдвөл энэ screen автоматаар update болно.
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseService.getUserProfileStream(),
          builder: (context, snapshot) {
            // Firestore document-ийн data.
            final data = snapshot.data?.data();

            // Хэрэглэгчийн нэр.
            // Эхлээд Firestore дээрх name-г авна.
            // Хэрвээ байхгүй бол FirebaseAuth displayName-г ашиглана.
            // Аль аль нь байхгүй бол "Хэрэглэгч" гэж default харуулна.
            final name = data?['name']?.toString() ??
                authUser?.displayName ??
                'Хэрэглэгч';

            // Хэрэглэгчийн имэйл.
            // Эхлээд Firestore email, дараа нь FirebaseAuth email, эцэст нь default text.
            final email = data?['email']?.toString() ??
                authUser?.email ??
                'Имэйл байхгүй';

            // Wallet balance.
            // Firestore дээр number төрөлтэй хадгалагдсан бол double болгож авна.
            final balanceValue = data?['balance'];
            final balance =
            balanceValue is num ? balanceValue.toDouble() : 0.0;

            return Column(
              children: [
                // Дээд талын profile header хэсэг.
                // Ногоон gradient background дээр avatar, нэр, email харагдана.
                Container(
                  height: 240,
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
                  child: Stack(
                    children: [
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

                      // Avatar, name, email хэсэг.
                      Positioned(
                        top: 38,
                        left: 24,
                        right: 24,
                        child: Column(
                          children: [
                            // Profile avatar.
                            // Одоогоор зураг upload хийх logic байхгүй тул person icon ашиглаж байна.
                            const CircleAvatar(
                              radius: 42,
                              backgroundColor: Colors.white,
                              child: Icon(
                                Icons.person_rounded,
                                color: Color(0xFF4D9791),
                                size: 54,
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Хэрэглэгчийн нэр.
                            Text(
                              name,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Хэрэглэгчийн email.
                            Text(
                              email,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Доод profile content.
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: Column(
                      children: [
                        // Balance card.
                        // Firestore users/{uid}/balance утгыг realtime харуулж байна.
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Нийт үлдэгдэл',
                                style: TextStyle(
                                  color: Color(0xFF777777),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                _money(balance),
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Имэйл мэдээлэл.
                        _ProfileMenuItem(
                          icon: Icons.email_rounded,
                          title: 'Имэйл',
                          subtitle: email,
                        ),

                        const SizedBox(height: 12),

                        // Firebase Authentication UID.
                        // UID нь Firebase дээр хэрэглэгчийг ялгах давтагдашгүй id юм.
                        _ProfileMenuItem(
                          icon: Icons.verified_user_rounded,
                          title: 'Account UID',
                          subtitle: authUser?.uid ?? 'UID байхгүй',
                        ),

                        const SizedBox(height: 12),

                        // Authentication provider-ийн тайлбар.
                        _ProfileMenuItem(
                          icon: Icons.lock_rounded,
                          title: 'Authentication',
                          subtitle: 'Firebase Authentication ашиглаж байна',
                        ),

                        const SizedBox(height: 24),

                        // Logout button.
                        // Дарвал FirebaseAuth signOut хийгдэж LoginScreen рүү буцна.
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: ElevatedButton.icon(
                            onPressed: () => _logout(context),
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text(
                              'Гарах',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF4D4D),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Доод navigation bar.
                // Энэ screen profile tab тул person icon active өнгөтэй байна.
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
                        child: Icon(
                          Icons.account_balance_wallet_outlined,
                          color: Colors.grey.shade400,
                          size: 34,
                        ),
                      ),

                      // Profile icon active.
                      const Icon(
                        Icons.person_rounded,
                        color: Color(0xFF4D9791),
                        size: 34,
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// Profile дээрх жижиг мэдээллийн card.
// Имэйл, UID, Authentication зэрэг мөрүүд ижил загвартай тул reusable widget болгосон.
class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          // Зүүн талын icon.
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFE8F8F5),
            child: Icon(
              icon,
              color: const Color(0xFF4D9791),
              size: 24,
            ),
          ),

          const SizedBox(width: 14),

          // Title болон subtitle.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Мэдээллийн гарчиг.
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                // Мэдээллийн утга.
                // UID урт байдаг тул maxLines 1, ellipsis ашиглаж тасалж байна.
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF777777),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}