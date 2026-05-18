import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'add_expense_screen.dart';
import 'connect_card_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'pending_bills_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';

// WalletScreen нь хэрэглэгчийн түрийвчний дэлгэц.
// Энэ screen дээр:
// 1. Нийт balance
// 2. Pending bill нэмэх button
// 3. Wallet top up хийх button
// 4. Transaction history
// 5. Pending bills tab руу шилжих хэсэг
// харагдана.
class WalletScreen extends StatelessWidget {
  static const String routeName = '/wallet';

  const WalletScreen({super.key});

  // Мөнгөн дүнг UI дээр нэг ижил format-тай харуулах method.
  // Жишээ: 25 -> "$ 25.00"
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  // Transaction amount-ийг type-аас нь хамаарч + эсвэл - тэмдэгтэй харуулна.
  // income/topup бол balance нэмдэг тул +,
  // expense бол balance хасдаг тул - гэж харуулж байна.
  String _formatAmount(String type, double amount) {
    if (type == 'income' || type == 'topup') {
      return '+ \$ ${amount.toStringAsFixed(2)}';
    }

    return '- \$ ${amount.toStringAsFixed(2)}';
  }

  // Transaction amount-ийн өнгийг сонгож байна.
  // Орлого, top up ногоон өнгөтэй, зарлага улаан өнгөтэй.
  Color _amountColor(String type) {
    if (type == 'income' || type == 'topup') {
      return const Color(0xFF17A965);
    }

    return const Color(0xFFFF4D4D);
  }

  // Transaction row-ийн зүүн талд харагдах жижиг тэмдэглэгээг сонгож байна.
  // Зарим service нэртэй transaction-д тусгай тэмдэг өгсөн.
  String _iconText(String title, String type) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('netflix')) return 'N';
    if (lowerTitle.contains('youtube')) return '▶';
    if (lowerTitle.contains('paypal')) return 'P';
    if (lowerTitle.contains('upwork')) return 'Up';
    if (lowerTitle.contains('wallet')) return '\$';

    if (type == 'income') return '+';
    if (type == 'topup') return '\$';
    return '-';
  }

  // Transaction row-ийн icon/text өнгийг title болон type-аас хамаарч сонгож байна.
  Color _iconColor(String title, String type) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('netflix')) return const Color(0xFFE50914);
    if (lowerTitle.contains('youtube')) return const Color(0xFFFF0000);
    if (lowerTitle.contains('paypal')) return const Color(0xFF0070BA);
    if (lowerTitle.contains('upwork')) return const Color(0xFF61D24F);

    if (type == 'income' || type == 'topup') return const Color(0xFF17A965);
    return const Color(0xFFFF4D4D);
  }

  // Firestore Timestamp-ийг уншигдах огноо болгож хувиргаж байна.
  // createdAt field serverTimestamp ашигладаг тул эхний мөчид null байж болно.
  // Тийм үед "Одоо" гэж түр харуулна.
  String _dateText(dynamic createdAt) {
    if (createdAt is Timestamp) {
      final date = createdAt.toDate();

      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }

    return 'Одоо';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar болон device-ийн ирмэгтэй давхцахаас хамгаалж байна.
      body: SafeArea(
        // User profile stream-ээр balance-ийг realtime уншиж байна.
        // Balance өөрчлөгдвөл WalletScreen автоматаар дахин build болно.
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseService.getUserProfileStream(),
          builder: (context, userSnapshot) {
            final userData = userSnapshot.data?.data();

            // Firestore users/{uid} document-оос balance field-ийг авч байна.
            // Number биш эсвэл байхгүй бол 0.0 гэж үзнэ.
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
                      // Буцах button, screen title, notification icon байрлаж байна.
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

                      // Header-ийн доороос эхлэх цагаан үндсэн panel.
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

                              // User profile stream-ээс авсан balance-ийг харуулж байна.
                              Text(
                                _money(balance),
                                style: const TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),

                              const SizedBox(height: 42),

                              // Wallet-ийн хоёр үндсэн action button.
                              // Нэмэх -> pending bill нэмэх screen
                              // Төлбөр -> card/top up screen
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

                                  // Wallet top up/card connect screen рүү шилжиж байна.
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

                              // Transaction болон pending bill хоёр tab шиг харагдах хэсэг.
                              Container(
                                height: 48,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F3F3),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  children: [
                                    // Одоогийн screen transaction list тул энэ tab active харагдана.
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
                                          'Гүйлгээнүүд',
                                          style: TextStyle(
                                            color: Color(0xFF777777),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Pending bills tab дээр дарахад PendingBillsScreen рүү шилжинэ.
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.pushReplacementNamed(
                                            context,
                                            PendingBillsScreen.routeName,
                                          );
                                        },
                                        child: Container(
                                          height: double.infinity,
                                          alignment: Alignment.center,
                                          child: const Text(
                                            'Хүлээгдэж буй гүйлгээ',
                                            style: TextStyle(
                                              color: Color(0xFF777777),
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 18),

                              // Transaction list.
                              // Firestore transactions collection-ийг realtime stream-ээр уншиж байна.
                              Expanded(
                                child: StreamBuilder<
                                    QuerySnapshot<Map<String, dynamic>>>(
                                  stream:
                                  FirebaseService.getTransactionsStream(),
                                  builder: (context, snapshot) {
                                    // Transaction data уншигдаж байх үед loading харуулна.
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
                                      return Center(
                                        child: Text(
                                          'Гүйлгээ уншихад алдаа гарлаа',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 14,
                                          ),
                                        ),
                                      );
                                    }

                                    // Firestore-оос ирсэн transaction document-ууд.
                                    final docs = snapshot.data?.docs ?? [];

                                    // Transaction байхгүй үед empty state message харуулна.
                                    if (docs.isEmpty) {
                                      return const Center(
                                        child: Text(
                                          'Одоогоор гүйлгээ байхгүй байна',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 14,
                                          ),
                                        ),
                                      );
                                    }

                                    // Transaction document бүрийг row болгон харуулж байна.
                                    return ListView.builder(
                                      padding: EdgeInsets.zero,
                                      itemCount: docs.length,
                                      itemBuilder: (context, index) {
                                        final data = docs[index].data();

                                        final title =
                                            data['title']?.toString() ??
                                                'Unknown';
                                        final type =
                                            data['type']?.toString() ??
                                                'expense';

                                        final amountValue = data['amount'];
                                        final amount = amountValue is num
                                            ? amountValue.toDouble()
                                            : 0.0;

                                        final createdAt = data['createdAt'];

                                        // Firestore data-г UI-д тохирох форматтай болгож row widget рүү дамжуулж байна.
                                        return _WalletTransactionRow(
                                          title: title,
                                          date: _dateText(createdAt),
                                          amount: _formatAmount(type, amount),
                                          amountColor: _amountColor(type),
                                          iconText: _iconText(title, type),
                                          iconTextColor:
                                          _iconColor(title, type),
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
                // Wallet screen active байгаа тул wallet icon ногоон өнгөтэй байна.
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

                      // Одоогийн active screen wallet тул navigation хийхгүй.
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
// "Нэмэх" болон "Төлбөр" button ижил design-тай учраас reusable widget болгосон.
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
        // Дугуй border-тэй icon button.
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

// Wallet screen дээр харагдах transaction row.
// Transaction бүр title, date, amount, icon гэсэн бүтэцтэй харагдана.
class _WalletTransactionRow extends StatelessWidget {
  final String title;
  final String date;
  final String amount;
  final Color amountColor;
  final String iconText;
  final Color iconTextColor;

  const _WalletTransactionRow({
    required this.title,
    required this.date,
    required this.amount,
    required this.amountColor,
    required this.iconText,
    required this.iconTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          // Transaction-ийн зүүн талын icon/text box.
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF7F5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              iconText,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: iconTextColor,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Transaction title болон date хэсэг.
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

          // Transaction amount.
          // amountColor нь income/topup эсвэл expense эсэхээс хамаарч ирнэ.
          Text(
            amount,
            style: TextStyle(
              color: amountColor,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}