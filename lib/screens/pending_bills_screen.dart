import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'add_expense_screen.dart';
import 'bill_details_screen.dart';
import 'connect_card_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// PendingBillsScreen нь төлөгдөөгүй bill-үүдийг харуулах дэлгэц.
// WalletScreen дээрх "Хүлээгдэж буй гүйлгээ" tab дээр дарахад энэ screen рүү орно.
//
// Энэ screen дээр:
// 1. Хэрэглэгчийн одоогийн balance
// 2. Pending bill нэмэх button
// 3. Wallet/top up хийх button
// 4. Firestore-оос уншсан pending bill list
// 5. Bill details screen рүү орох "Төлөх" button
// харагдана.
class PendingBillsScreen extends StatelessWidget {
  static const String routeName = '/pending_bills';

  const PendingBillsScreen({super.key});

  // Мөнгөн дүнг нэг format-тай харуулах method.
  // Жишээ: 130 -> "$ 130.00"
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  // Bill-ийн title болон Firestore дээр хадгалсан icon string-ээс хамаарч icon сонгож байна.
  // Жишээ нь youtube бол play icon, electricity бол bolt icon гарна.
  IconData _billIcon(String title, String icon) {
    final lowerTitle = title.toLowerCase();
    final lowerIcon = icon.toLowerCase();

    if (lowerTitle.contains('youtube') || lowerIcon.contains('youtube')) {
      return Icons.play_arrow_rounded;
    }

    if (lowerTitle.contains('electric') || lowerIcon.contains('electricity')) {
      return Icons.bolt_rounded;
    }

    if (lowerTitle.contains('rent') ||
        lowerTitle.contains('house') ||
        lowerIcon.contains('home')) {
      return Icons.home_rounded;
    }

    if (lowerTitle.contains('spotify') || lowerIcon.contains('spotify')) {
      return Icons.music_note_rounded;
    }

    // Дээрх нөхцөлүүдэд таарахгүй бол ерөнхий receipt icon ашиглана.
    return Icons.receipt_long_rounded;
  }

  // Bill-ийн icon өнгийг title/icon string-ээс хамаарч сонгож байна.
  // Youtube улаан, Spotify ногоон, бусад bill app-ийн үндсэн ногоон өнгөтэй байна.
  Color _billIconColor(String title, String icon) {
    final lowerTitle = title.toLowerCase();
    final lowerIcon = icon.toLowerCase();

    if (lowerTitle.contains('youtube') || lowerIcon.contains('youtube')) {
      return const Color(0xFFFF0000);
    }

    if (lowerTitle.contains('spotify') || lowerIcon.contains('spotify')) {
      return const Color(0xFF1DB954);
    }

    return const Color(0xFF4D9791);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar болон device-ийн ирмэгтэй давхцахаас хамгаална.
      body: SafeArea(
        // User profile stream-ээр balance-ийг realtime уншиж байна.
        // Balance өөрчлөгдвөл энэ screen дээрх balance автоматаар update болно.
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseService.getUserProfileStream(),
          builder: (context, userSnapshot) {
            final userData = userSnapshot.data?.data();

            // Firestore users/{uid} document-оос balance field авч байна.
            // Хэрвээ balance байхгүй эсвэл number биш бол 0.0 гэж үзнэ.
            final balanceValue = userData?['balance'];
            final balance =
            balanceValue is num ? balanceValue.toDouble() : 0.0;

            return Column(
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

                      // Header-ийн title row.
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
                                  'Түрүүвч',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),

                            // Notification icon дээр дарахад NotificationsScreen route-ийг дуудаж байна.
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

                      // Header-ийн доороос эхлэх цагаан panel.
                      Positioned(
                        top: 170,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(24, 42, 24, 0),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(28),
                              topRight: Radius.circular(28),
                            ),
                          ),
                          child: Column(
                            children: [
                              // Balance title.
                              const Text(
                                'Нийт үлдэгдэл',
                                style: TextStyle(
                                  color: Color(0xFF7E7E7E),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 8),

                              // Firestore user profile-оос авсан balance-ийг харуулж байна.
                              Text(
                                _money(balance),
                                style: const TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),

                              const SizedBox(height: 42),

                              // Wallet-ийн action button-ууд.
                              // Нэмэх -> pending bill нэмэх
                              // Төлбөр -> wallet/card цэнэглэх screen
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceEvenly,
                                children: [
                                  // Pending bill нэмэх screen рүү шилжиж байна.
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pushNamed(
                                        context,
                                        AddExpenseScreen.routeName,
                                      );
                                    },
                                    child: const _WalletActionButton(
                                      icon: Icons.add_rounded,
                                      label: 'Нэмэх',
                                    ),
                                  ),

                                  // Wallet top up/card screen рүү шилжиж байна.
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.pushNamed(
                                        context,
                                        ConnectCardScreen.routeName,
                                      );
                                    },
                                    child: const _WalletActionButton(
                                      icon: Icons.qr_code_rounded,
                                      label: 'Төлбөр',
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 40),

                              // Transaction болон pending bills tab section.
                              Container(
                                height: 48,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F3F3),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  children: [
                                    // "Гүйлгээнүүд" tab дээр дарахад WalletScreen рүү буцна.
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.pushReplacementNamed(
                                            context,
                                            WalletScreen.routeName,
                                          );
                                        },
                                        child: Container(
                                          height: double.infinity,
                                          alignment: Alignment.center,
                                          child: const Text(
                                            'Гүйлгээнүүд',
                                            style: TextStyle(
                                              color: Color(0xFF777777),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Одоогийн screen pending bills тул энэ tab active style-тай байна.
                                    Expanded(
                                      child: Container(
                                        height: double.infinity,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                          BorderRadius.circular(22),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                              Colors.black.withOpacity(0.04),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Text(
                                          'Хүлээгдэж буй гүйлгээ',
                                          style: TextStyle(
                                            color: Color(0xFF777777),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),

                              // Pending bill list.
                              // Firestore bills collection-оос зөвхөн status == pending bill-үүдийг realtime уншина.
                              Expanded(
                                child: StreamBuilder<
                                    QuerySnapshot<Map<String, dynamic>>>(
                                  stream:
                                  FirebaseService.getPendingBillsStream(),
                                  builder: (context, snapshot) {
                                    // Pending bill data уншигдаж байх үед loading харуулна.
                                    if (snapshot.connectionState ==
                                        ConnectionState.waiting) {
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: Color(0xFF4D9791),
                                        ),
                                      );
                                    }

                                    // Firestore stream дээр алдаа гарвал error message харуулна.
                                    if (snapshot.hasError) {
                                      return const Center(
                                        child: Text(
                                          'Хүлээгдэж буй төлбөр уншихад алдаа гарлаа',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      );
                                    }

                                    // Firestore-оос ирсэн pending bill document-ууд.
                                    final docs = snapshot.data?.docs ?? [];

                                    // Pending bill байхгүй үед empty state message харуулна.
                                    if (docs.isEmpty) {
                                      return const Center(
                                        child: Text(
                                          'Хүлээгдэж буй төлбөр байхгүй байна',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      );
                                    }

                                    // Pending bill бүрийг list row болгон харуулж байна.
                                    return ListView.builder(
                                      padding: EdgeInsets.zero,
                                      itemCount: docs.length,
                                      itemBuilder: (context, index) {
                                        final doc = docs[index];
                                        final data = doc.data();

                                        // Firestore document id-г billId болгон ашиглана.
                                        // Дараа нь төлөх үед яг энэ bill-ийг update хийхэд хэрэгтэй.
                                        final billId = doc.id;

                                        final title =
                                            data['title']?.toString() ??
                                                'Unknown Bill';

                                        final date =
                                            data['dueDate']?.toString() ??
                                                'Огноо байхгүй';

                                        final icon =
                                            data['icon']?.toString() ?? '';

                                        final amountValue = data['amount'];
                                        final feeValue = data['fee'];

                                        final amount = amountValue is num
                                            ? amountValue.toDouble()
                                            : 0.0;

                                        final fee = feeValue is num
                                            ? feeValue.toDouble()
                                            : 0.0;

                                        // Firestore data-г UI row-д тохирох байдлаар дамжуулж байна.
                                        return _PendingBillRow(
                                          billId: billId,
                                          title: title,
                                          date: date,
                                          amount: amount,
                                          fee: fee,
                                          icon: _billIcon(title, icon),
                                          iconColor:
                                          _billIconColor(title, icon),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Доод navigation bar.
                // Энэ screen wallet section-д хамаарах тул wallet icon active байна.
                Container(
                  height: 78,
                  color: Colors.white,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // Home icon дээр дарахад HomeScreen рүү шилжинэ.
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

                      // Statistics icon дээр дарахад StatisticsScreen рүү шилжинэ.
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

                      // Wallet icon active байгаа тул ногоон өнгөтэй.
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF4D9791),
                        size: 34,
                      ),

                      // Profile icon дээр дарахад ProfileScreen рүү шилжинэ.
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
            );
          },
        ),
      ),
    );
  }
}

// Wallet дээрх дугуй action button.
// Энэ widget-ийг "Нэмэх" болон "Төлбөр" button-д дахин ашиглаж байна.
class _WalletActionButton extends StatelessWidget {
  final IconData icon;
  final String label;

  const _WalletActionButton({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Дугуй хүрээтэй icon button.
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF4D9791),
              width: 1.2,
            ),
          ),
          child: Icon(
            icon,
            color: const Color(0xFF4D9791),
            size: 30,
          ),
        ),

        const SizedBox(height: 10),

        // Button-ийн доорх label.
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF333333),
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// Pending bill-ийн нэг мөрийг харуулах widget.
// Title, due date, icon болон "Төлөх" button-ийг агуулна.
class _PendingBillRow extends StatelessWidget {
  final String billId;
  final String title;
  final String date;
  final double amount;
  final double fee;
  final IconData icon;
  final Color iconColor;

  const _PendingBillRow({
    required this.billId,
    required this.title,
    required this.date,
    required this.amount,
    required this.fee,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          // Bill-ийн icon box.
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF7F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: iconColor,
              size: 27,
            ),
          ),

          const SizedBox(width: 12),

          // Bill title болон төлөх огноо.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  date,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          // "Төлөх" button.
          // Энэ button дээр дарахад BillDetailsScreen рүү очно.
          // billId, title, date, amount, fee зэрэг мэдээллийг arguments-аар дамжуулж байна.
          GestureDetector(
            onTap: () {
              Navigator.pushNamed(
                context,
                BillDetailsScreen.routeName,
                arguments: {
                  'billId': billId,
                  'title': title,
                  'date': date,
                  'amount': amount,
                  'fee': fee,
                },
              );
            },
            child: Container(
              width: 92,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F8F5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Төлөх',
                style: TextStyle(
                  color: Color(0xFF4D9791),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}