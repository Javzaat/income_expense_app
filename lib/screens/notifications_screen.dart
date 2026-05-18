import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'home_screen.dart';
import 'wallet_screen.dart';

// NotificationsScreen нь хэрэглэгчийн хүлээгдэж буй төлбөрүүдийг мэдэгдэл хэлбэрээр харуулах дэлгэц.
//
// Энэ screen дээр:
// 1. Firestore-оос pending bill-үүдийг realtime уншина.
// 2. Pending bill бүрийг notification card болгож харуулна.
// 3. Bill-ийн нэр, төлөх огноо, нийт төлөх дүн харагдана.
// 4. Pending bill байхгүй бол "Одоогоор шинэ мэдэгдэл алга" гэж харуулна.
//
// Энэ app дээр notification нь тусдаа push notification биш,
// харин Firestore дээр байгаа pending bill data-г notification list шиг харуулж байгаа хэсэг юм.
class NotificationsScreen extends StatelessWidget {
  static const String routeName = '/notifications';

  const NotificationsScreen({super.key});

  // Мөнгөн дүнг UI дээр нэг format-тай харуулах method.
  // Жишээ: 50 -> "$ 50.00"
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar болон device-ийн ирмэгтэй давхцахаас хамгаална.
      body: SafeArea(
        child: Column(
          children: [
            // Дээд талын header хэсэг.
            // Энд screen title болон notification-ийн богино тайлбар харагдана.
            Container(
              height: 190,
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

                  // Header-ийн title row.
                  // Зүүн талд back button, голд title, баруун талд хоосон зай байна.
                  // Баруун талын SizedBox нь title-ийг яг голлуулж харагдуулахад хэрэгтэй.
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
                              'Мэдэгдэл',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),

                        // Back button-ийн өргөнтэй ойролцоо хоосон зай.
                        // Ингэснээр title нэг тал руу хазайхгүй.
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),

                  // Header subtitle.
                  const Positioned(
                    top: 92,
                    left: 24,
                    right: 24,
                    child: Text(
                      'Хүлээгдэж буй төлбөрүүдийн сануулга',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Notification list хэсэг.
            Expanded(
              // Pending bill-үүдийг Firestore-оос realtime уншиж байна.
              // FirebaseService.getPendingBillsStream() нь users/{uid}/bills дотроос
              // status == pending bill-үүдийг stream хэлбэрээр буцаадаг.
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseService.getPendingBillsStream(),
                builder: (context, snapshot) {
                  // Firestore data уншигдаж байх үед loading indicator харуулна.
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFF4D9791),
                      ),
                    );
                  }

                  // Stream унших үед алдаа гарвал message харуулна.
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Мэдэгдэл уншихад алдаа гарлаа',
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  // Pending bill document-ууд.
                  // Data байхгүй бол хоосон list гэж үзнэ.
                  final docs = snapshot.data?.docs ?? [];

                  // Pending bill байхгүй үед empty state message харуулна.
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text(
                        'Одоогоор шинэ мэдэгдэл алга',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }

                  // Pending bill бүрийг notification card болгож харуулна.
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data();

                      // Bill title.
                      final title = data['title']?.toString() ?? 'Bill';

                      // Bill-ийн төлөх огноо.
                      final dueDate =
                          data['dueDate']?.toString() ?? 'Огноо байхгүй';

                      // Нийт төлөх дүнг авах хэсэг.
                      // Firestore дээр total field байвал түүнийг ашиглана.
                      // total байхгүй бол amount field-ийг fallback болгож ашиглана.
                      final totalValue = data['total'];
                      final amountValue = data['amount'];

                      final total = totalValue is num
                          ? totalValue.toDouble()
                          : amountValue is num
                          ? amountValue.toDouble()
                          : 0.0;

                      return _NotificationCard(
                        title: '$title төлөх шаардлагатай',
                        subtitle: 'Төлөх огноо: $dueDate',
                        amount: _money(total),
                      );
                    },
                  );
                },
              ),
            ),

            // Доод navigation bar.
            // Энэ screen notification popup шиг нээгдэж байгаа ч доод navigation үлдсэн.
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

                  // Statistics icon.
                  // Одоогийн код дээр navigation нэмээгүй байгаа.
                  // Хэрвээ хүсвэл StatisticsScreen import хийгээд pushReplacementNamed нэмэж болно.
                  Icon(
                    Icons.bar_chart_rounded,
                    color: Colors.grey.shade400,
                    size: 34,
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

                  // Profile icon.
                  // Одоогийн код дээр navigation нэмээгүй байгаа.
                  // Хэрвээ хүсвэл ProfileScreen import хийгээд pushReplacementNamed нэмэж болно.
                  Icon(
                    Icons.person_outline_rounded,
                    color: Colors.grey.shade400,
                    size: 34,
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

// NotificationCard нь нэг pending bill-ийн сануулгыг харуулах reusable widget.
//
// Card дээр:
// 1. Notification icon
// 2. Title
// 3. Due date
// 4. Amount
// харагдана.
class _NotificationCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String amount;

  const _NotificationCard({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          // Зүүн талын notification icon.
          const CircleAvatar(
            radius: 24,
            backgroundColor: Color(0xFFE8F8F5),
            child: Icon(
              Icons.notifications_active_rounded,
              color: Color(0xFF4D9791),
              size: 26,
            ),
          ),

          const SizedBox(width: 14),

          // Notification title болон subtitle.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Notification title.
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 4),

                // Due date буюу төлөх огноо.
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF777777),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Баруун талын нийт төлөх дүн.
          Text(
            amount,
            style: const TextStyle(
              color: Color(0xFFFF4D4D),
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}