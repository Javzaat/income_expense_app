import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// HomeScreen нь login хийсний дараа хэрэглэгчид хамгийн түрүүнд харагдах үндсэн дэлгэц.
// Энэ screen дээр хэрэглэгчийн нэр, нийт balance, орлого, зарлага,
// мөн сүүлийн гүйлгээний түүхийг Firestore-оос realtime байдлаар уншиж харуулна.
class HomeScreen extends StatelessWidget {
  static const String routeName = '/home';

  const HomeScreen({super.key});

  // Мөнгөн дүнг UI дээр нэг форматтай харуулах method.
  // Жишээ нь 120 гэдэг тоог "$ 120.00" болгож харуулна.
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  // Одоогийн цагийг ашиглаж мэндчилгээний текстийг сонгож байна.
  // App нээгдэх эсвэл screen дахин build болох үед тухайн цагийн дагуу өөр greeting гарна.
  String _greetingText() {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 12) {
      return 'Өглөөний мэнд?';
    } else if (hour >= 12 && hour < 17) {
      return 'Өдрийн мэнд?';
    } else if (hour >= 17 && hour < 21) {
      return 'Оройн мэнд?';
    } else {
      return 'Сайхан амраарай?';
    }
  }

  // Transaction-ийн type-аас хамаарч мөнгөн дүнг нэмэх эсвэл хасах тэмдэгтэй харуулна.
  // income/topup бол +, expense бол - гэж харагдана.
  String _formatAmount(String type, double amount) {
    if (type == 'income' || type == 'topup') {
      return '+ \$ ${amount.toStringAsFixed(2)}';
    }

    return '- \$ ${amount.toStringAsFixed(2)}';
  }

  // Transaction-ийн type-аас хамаарч amount-ийн өнгийг сонгож байна.
  // Орлого болон top up ногоон, зарлага улаан өнгөтэй харагдана.
  Color _amountColor(String type) {
    if (type == 'income' || type == 'topup') {
      return const Color(0xFF17A965);
    }

    return const Color(0xFFFF4D4D);
  }

  // Transaction row-ийн зүүн талд харагдах жижиг text/icon-ийг title болон type-аас нь сонгож байна.
  // Зарим түгээмэл service нэрүүдийг ялгаж тусгай тэмдэглэгээ өгсөн.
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

  // Transaction row-ийн icon/text өнгийг сонгож байна.
  // Жишээ нь Netflix улаан, PayPal цэнхэр, Upwork ногоон гэх мэт.
  Color _iconColor(String title, String type) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('netflix')) return const Color(0xFFE50914);
    if (lowerTitle.contains('youtube')) return const Color(0xFFFF0000);
    if (lowerTitle.contains('paypal')) return const Color(0xFF0070BA);
    if (lowerTitle.contains('upwork')) return const Color(0xFF62D54F);

    if (type == 'income' || type == 'topup') return const Color(0xFF17A965);
    return const Color(0xFFFF4D4D);
  }

  // Firestore-оос ирсэн Timestamp-ийг app дээр харагдах огнооны текст болгож байна.
  // createdAt нь Timestamp байвал yyyy-mm-dd хэлбэрээр харуулна.
  // Timestamp хараахан ирээгүй үед "Одоо" гэж түр харуулна.
  String _dateText(dynamic createdAt) {
    if (createdAt is Timestamp) {
      final date = createdAt.toDate();

      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }

    return 'Одоо';
  }

  // Transaction list-ээс нийт орлогыг тооцоолж байна.
  // income болон topup type-тэй transaction-ууд balance нэмдэг тул орлогод тооцсон.
  double _calculateIncome(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    double total = 0;

    for (final doc in docs) {
      final data = doc.data();
      final type = data['type']?.toString() ?? '';
      final amountValue = data['amount'];

      if (type == 'income' || type == 'topup') {
        if (amountValue is num) {
          total += amountValue.toDouble();
        }
      }
    }

    return total;
  }

  // Transaction list-ээс нийт зарлагыг тооцоолж байна.
  // expense type-тэй transaction-уудыг нийлүүлж total expense гаргана.
  double _calculateExpense(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    double total = 0;

    for (final doc in docs) {
      final data = doc.data();
      final type = data['type']?.toString() ?? '';
      final amountValue = data['amount'];

      if (type == 'expense') {
        if (amountValue is num) {
          total += amountValue.toDouble();
        }
      }
    }

    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea ашиглаж status bar болон device-ийн ирмэгтэй давхцахаас хамгаалж байна.
      body: SafeArea(
        // Эхний StreamBuilder нь user profile document-ийг realtime уншина.
        // Энэ stream-ээр name болон balance утгуудыг авна.
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseService.getUserProfileStream(),
          builder: (context, userSnapshot) {
            final userData = userSnapshot.data?.data();

            // Firestore дээр name байхгүй үед default нэр харуулна.
            final userName = userData?['name']?.toString() ?? 'Хэрэглэгч';

            // Firestore дээр хадгалагдсан balance-ийг double болгож авч байна.
            // Хэрвээ balance байхгүй эсвэл number биш бол 0.0 гэж үзнэ.
            final balanceValue = userData?['balance'];
            final balance =
            balanceValue is num ? balanceValue.toDouble() : 0.0;

            // Хоёр дахь StreamBuilder нь transaction collection-ийг realtime уншина.
            // User profile болон transaction хоёр тусдаа stream учраас ингэж давхар ашигласан.
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseService.getTransactionsStream(),
              builder: (context, transactionSnapshot) {
                // Transaction document-уудыг docs list болгож авч байна.
                final docs = transactionSnapshot.data?.docs ?? [];

                // Transaction list дээр үндэслэж income болон expense total-ийг тооцоолж байна.
                final incomeTotal = _calculateIncome(docs);
                final expenseTotal = _calculateExpense(docs);

                return Column(
                  children: [
                    // Дээд хэсэгт ногоон background, мэндчилгээ, balance card байрлана.
                    SizedBox(
                      height: 360,
                      width: double.infinity,
                      child: Stack(
                        children: [
                          // Home screen-ийн дээд gradient background.
                          Container(
                            height: 285,
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF3DA5A0),
                                  Color(0xFF2F8B85),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),

                          // Header дээрх дугуй decoration.
                          // UI-г илүү зөөлөн харагдуулах visual элемент.
                          Positioned(
                            top: -35,
                            left: 75,
                            child: Container(
                              width: 145,
                              height: 145,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.08),
                                  width: 18,
                                ),
                              ),
                            ),
                          ),

                          // Зүүн талын бүдэг дугуй decoration.
                          Positioned(
                            top: 70,
                            left: -45,
                            child: Container(
                              width: 160,
                              height: 160,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.06),
                              ),
                            ),
                          ),

                          // Мэндчилгээ, хэрэглэгчийн нэр, notification icon байрлах хэсэг.
                          Positioned(
                            top: 52,
                            left: 24,
                            right: 24,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      // Одоогийн цагийн дагуу мэндчилгээний текстийг харуулж байна.
                                      Text(
                                        _greetingText(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),

                                      const SizedBox(height: 6),

                                      // Firestore user profile-оос авсан хэрэглэгчийн нэр.
                                      Text(
                                        userName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 23,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 12),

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
                                      color: Colors.white.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.notifications_none_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Нийт үлдэгдэл, орлого, зарлагыг харуулах card.
                          Positioned(
                            top: 150,
                            left: 20,
                            right: 20,
                            child: Container(
                              height: 190,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2F837E),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF2F837E)
                                        .withOpacity(0.35),
                                    blurRadius: 24,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Balance card-ийн title row.
                                  const Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Нийт үлдэгдэл ^',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Icon(
                                        Icons.more_horiz,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 8),

                                  // Firestore user document дээрх balance утгыг харуулж байна.
                                  Text(
                                    _money(balance),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 34,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),

                                  const Spacer(),

                                  // Орлого болон зарлагын нийт дүнг хоёр жижиг хэсгээр харуулж байна.
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      _BalanceInfo(
                                        icon: Icons.arrow_downward_rounded,
                                        label: 'Орлого',
                                        amount: _money(incomeTotal),
                                      ),
                                      _BalanceInfo(
                                        icon: Icons.arrow_upward_rounded,
                                        label: 'Зарлага',
                                        amount: _money(expenseTotal),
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

                    // Доод хэсэгт сүүлийн transaction list харагдана.
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),

                            // Transaction section-ийн гарчиг болон "Бүгдийг харах" button.
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Гүйлгээний Түүх',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.black,
                                  ),
                                ),

                                // Бүгдийг харах дээр дарахад WalletScreen рүү шилжинэ.
                                // Wallet screen дээр transaction-уудыг илүү дэлгэрэнгүй харуулна.
                                TextButton(
                                  onPressed: () {
                                    Navigator.pushNamed(
                                      context,
                                      WalletScreen.routeName,
                                    );
                                  },
                                  child: const Text(
                                    'Бүгдийг харах',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 4),

                            // Transaction stream уншигдаж байх үед loading indicator харуулна.
                            if (transactionSnapshot.connectionState ==
                                ConnectionState.waiting)
                              const Expanded(
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF4D9791),
                                  ),
                                ),
                              )

                            // Firestore-оос transaction унших үед алдаа гарвал message харуулна.
                            else if (transactionSnapshot.hasError)
                              const Expanded(
                                child: Center(
                                  child: Text(
                                    'Гүйлгээ уншихад алдаа гарлаа',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              )

                            // Transaction байхгүй үед хоосон төлөвийн message харуулна.
                            else if (docs.isEmpty)
                                const Expanded(
                                  child: Center(
                                    child: Text(
                                      'Одоогоор гүйлгээ байхгүй байна',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                )

                              // Transaction байвал сүүлийн 4 ширхэгийг л Home screen дээр харуулна.
                              // Бүгдийг харах бол WalletScreen дээр очно.
                              else
                                Expanded(
                                  child: ListView.builder(
                                    padding: EdgeInsets.zero,
                                    itemCount: docs.length > 4 ? 4 : docs.length,
                                    itemBuilder: (context, index) {
                                      final data = docs[index].data();

                                      final title =
                                          data['title']?.toString() ?? 'Unknown';
                                      final type =
                                          data['type']?.toString() ?? 'expense';

                                      final amountValue = data['amount'];
                                      final amount = amountValue is num
                                          ? amountValue.toDouble()
                                          : 0.0;

                                      final createdAt = data['createdAt'];

                                      // Firestore transaction data-г UI row-д тохирох format болгож дамжуулж байна.
                                      return _TransactionRow(
                                        title: title,
                                        subtitle: _dateText(createdAt),
                                        amount: _formatAmount(type, amount),
                                        amountColor: _amountColor(type),
                                        iconText: _iconText(title, type),
                                        iconTextColor: _iconColor(title, type),
                                      );
                                    },
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ),

                    // Доод navigation bar.
                    // Home одоо active screen тул home icon ногоон өнгөтэй байна.
                    Container(
                      height: 78,
                      color: Colors.white,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          // Одоогийн screen Home тул icon дээр navigation хийх шаардлагагүй.
                          const Icon(
                            Icons.home_rounded,
                            color: Color(0xFF4D9791),
                            size: 34,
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

                          // Wallet icon дээр дарахад WalletScreen рүү шилжинэ.
                          GestureDetector(
                            onTap: () {
                              Navigator.pushNamed(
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
            );
          },
        ),
      ),
    );
  }
}

// Balance card доторх нэг жижиг info хэсэг.
// Орлого болон зарлагын хэсгийг адилхан UI-тай харуулахын тулд reusable widget болгосон.
class _BalanceInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amount;

  const _BalanceInfo({
    required this.icon,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Орлого/зарлагын жижиг icon.
        CircleAvatar(
          radius: 13,
          backgroundColor: Colors.white.withOpacity(0.16),
          child: Icon(
            icon,
            size: 17,
            color: Colors.white,
          ),
        ),

        const SizedBox(width: 8),

        // Label болон amount-ийг босоо байдлаар харуулна.
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              amount,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// Transaction list дээр харагдах нэг мөрийн reusable widget.
// Home screen дээр transaction бүрийг title, date, amount, icon гэсэн бүтэцтэй харуулна.
class _TransactionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String amount;
  final Color amountColor;
  final String iconText;
  final Color iconTextColor;

  const _TransactionRow({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.amountColor,
    required this.iconText,
    required this.iconTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          // Зүүн талын icon/text box.
          // Service name эсвэл transaction type-оос хамаарч өөр текст, өнгөтэй байна.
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
                fontWeight: FontWeight.w800,
                color: iconTextColor,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Transaction-ийн нэр болон огноо.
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
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          // Баруун талд transaction amount харагдана.
          // Орлого бол ногоон, зарлага бол улаан өнгөтэй.
          Text(
            amount,
            style: TextStyle(
              color: amountColor,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}