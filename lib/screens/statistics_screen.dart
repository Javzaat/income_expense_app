import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'home_screen.dart';
import 'wallet_screen.dart';
import 'profile_screen.dart';

// StatisticsScreen нь хэрэглэгчийн санхүүгийн ерөнхий тоймыг харуулах дэлгэц.
//
// Энэ screen дээр:
// 1. Нийт орлого
// 2. Wallet цэнэглэлт
// 3. Нийт зарлага
// 4. Хүлээгдэж буй төлбөр
// 5. Гүйлгээний тоо
// 6. Цэвэр өөрчлөлт
// 7. Paid expense болон pending bill-ийн progress
// харагдана.
//
// Data-г Firebase Firestore-оос realtime уншиж байгаа.
// Transactions collection өөрчлөгдвөл statistic автоматаар шинэчлэгдэнэ.
class StatisticsScreen extends StatelessWidget {
  static const String routeName = '/statistics';

  const StatisticsScreen({super.key});

  // Мөнгөн дүнг нэг хэлбэрээр харуулах method.
  // Жишээ: 120 -> "$ 120.00"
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
            // Энд screen title болон богино тайлбар харагдана.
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

                  // Header title.
                  const Positioned(
                    top: 40,
                    left: 24,
                    right: 24,
                    child: Text(
                      'Статистик',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),

                  // Header subtitle.
                  const Positioned(
                    top: 82,
                    left: 24,
                    right: 24,
                    child: Text(
                      'Орлого, зарлага болон төлбөрийн тойм',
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

            // Гол statistic content хэсэг.
            Expanded(
              // Эхний stream нь transactions collection-ийг realtime уншина.
              // Энэ collection-д topup, income, expense төрлийн гүйлгээнүүд хадгалагдана.
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseService.getTransactionsStream(),
                builder: (context, transactionSnapshot) {
                  // Snapshot-оос transaction document-уудыг авч байна.
                  // Data ирээгүй үед хоосон list гэж үзнэ.
                  final transactionDocs = transactionSnapshot.data?.docs ?? [];

                  // Statistic-д хэрэгтэй нийт дүнгүүд.
                  double incomeTotal = 0;
                  double expenseTotal = 0;
                  double topUpTotal = 0;

                  // Transaction бүрийг шалгаж type-аас нь хамаарч өөр total дээр нэмнэ.
                  for (final doc in transactionDocs) {
                    final data = doc.data();

                    final type = data['type']?.toString() ?? '';
                    final amountValue = data['amount'];

                    final amount =
                    amountValue is num ? amountValue.toDouble() : 0.0;

                    // income бол тусдаа орлого гэж тооцно.
                    if (type == 'income') {
                      incomeTotal += amount;
                    }
                    // topup бол wallet цэнэглэлт гэж тусдаа тооцно.
                    else if (type == 'topup') {
                      topUpTotal += amount;
                    }
                    // expense бол зарлага гэж тооцно.
                    else if (type == 'expense') {
                      expenseTotal += amount;
                    }
                  }

                  // Хоёр дахь stream нь pending bill-үүдийг realtime уншина.
                  // Transactions stream дотор nested StreamBuilder ашиглаж байгаа нь
                  // transaction болон pending bill data хоёрыг нэг дэлгэц дээр хамт тооцоход хэрэгтэй.
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseService.getPendingBillsStream(),
                    builder: (context, pendingSnapshot) {
                      final pendingDocs = pendingSnapshot.data?.docs ?? [];

                      double pendingTotal = 0;

                      // Pending bill бүрийн total дүнг нийлүүлж байна.
                      // total field байхгүй үед amount field-ийг ашиглаж fallback хийж байна.
                      for (final doc in pendingDocs) {
                        final data = doc.data();

                        final totalValue = data['total'];
                        final amountValue = data['amount'];

                        if (totalValue is num) {
                          pendingTotal += totalValue.toDouble();
                        } else if (amountValue is num) {
                          pendingTotal += amountValue.toDouble();
                        }
                      }

                      // Цэвэр өөрчлөлт.
                      // Орлого + wallet цэнэглэлт - зарлага гэж тооцож байна.
                      final net = incomeTotal + topUpTotal - expenseTotal;

                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                        child: Column(
                          children: [
                            // Дээд талын 2 summary card:
                            // Нийт орлого, цэнэглэлт.
                            Row(
                              children: [
                                Expanded(
                                  child: _SummaryCard(
                                    title: 'Нийт орлого',
                                    value: _money(incomeTotal),
                                    icon: Icons.arrow_downward_rounded,
                                    color: const Color(0xFF17A965),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _SummaryCard(
                                    title: 'Цэнэглэлт',
                                    value: _money(topUpTotal),
                                    icon: Icons.account_balance_wallet_rounded,
                                    color: const Color(0xFF4D9791),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 14),

                            // Дараагийн 2 summary card:
                            // Нийт зарлага, pending bill.
                            Row(
                              children: [
                                Expanded(
                                  child: _SummaryCard(
                                    title: 'Нийт зарлага',
                                    value: _money(expenseTotal),
                                    icon: Icons.arrow_upward_rounded,
                                    color: const Color(0xFFFF4D4D),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: _SummaryCard(
                                    title: 'Pending bill',
                                    value: _money(pendingTotal),
                                    icon: Icons.receipt_long_rounded,
                                    color: const Color(0xFFFF9800),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 22),

                            // Санхүүгийн дүгнэлт card.
                            // Энд нийт transaction count, pending bill count, net change харагдана.
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Санхүүгийн дүгнэлт',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.black,
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  // Firestore transactions collection-ийн document count.
                                  _StatLine(
                                    label: 'Гүйлгээний тоо',
                                    value: '${transactionDocs.length}',
                                  ),

                                  const SizedBox(height: 12),

                                  // Firestore bills collection дотор status pending байгаа bill-ийн тоо.
                                  _StatLine(
                                    label: 'Хүлээгдэж буй төлбөр',
                                    value: '${pendingDocs.length}',
                                  ),

                                  const SizedBox(height: 12),

                                  // Net positive бол ногоон, negative бол улаан өнгөөр харуулна.
                                  _StatLine(
                                    label: 'Цэвэр өөрчлөлт',
                                    value: _money(net),
                                    valueColor: net >= 0
                                        ? const Color(0xFF17A965)
                                        : const Color(0xFFFF4D4D),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 22),

                            // Зарлагын төлөв card.
                            // Paid expense болон pending bill-ийн харьцааг progress bar-аар үзүүлнэ.
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Зарлагын төлөв',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  // Аль хэдийн төлөгдсөн зарлага.
                                  _ProgressBar(
                                    label: 'Paid expenses',
                                    value: expenseTotal,
                                    maxValue: expenseTotal + pendingTotal,
                                    color: const Color(0xFFFF4D4D),
                                  ),

                                  const SizedBox(height: 16),

                                  // Одоогоор хүлээгдэж буй bill.
                                  _ProgressBar(
                                    label: 'Pending bills',
                                    value: pendingTotal,
                                    maxValue: expenseTotal + pendingTotal,
                                    color: const Color(0xFFFF9800),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Доод navigation bar.
            // Энэ screen statistics tab тул chart icon active өнгөтэй байна.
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

                  // Statistics icon active.
                  const Icon(
                    Icons.bar_chart_rounded,
                    color: Color(0xFF4D9791),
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
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: Colors.grey.shade400,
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

// SummaryCard нь statistic-ийн жижиг card-уудыг харуулдаг reusable widget.
// Орлого, цэнэглэлт, зарлага, pending bill гэсэн 4 card дээр ашиглагдана.
class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 128,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card-ийн icon.
          // color.withOpacity ашиглаж icon-ийн background-ийг бүдэг өнгөтэй болгож байна.
          CircleAvatar(
            radius: 19,
            backgroundColor: color.withOpacity(0.12),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),

          const Spacer(),

          // Card title.
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF777777),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          // Card value.
          Text(
            value,
            style: const TextStyle(
              color: Colors.black,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

// Statistic-ийн нэг мөрийг харуулах reusable widget.
// Жишээ: "Гүйлгээний тоо" - "5"
class _StatLine extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _StatLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Зүүн талын label.
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF777777),
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),

        // Баруун талын value.
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.black,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

// ProgressBar нь paid expense болон pending bill-ийн харьцааг харуулах widget.
// value / maxValue гэсэн харьцаагаар progress bar-ийн дүүргэлтийг тооцно.
class _ProgressBar extends StatelessWidget {
  final String label;
  final double value;
  final double maxValue;
  final Color color;

  const _ProgressBar({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    // maxValue 0 эсвэл түүнээс бага байвал 0% гэж үзнэ.
    // Үгүй бол value / maxValue харьцааг 0-1 хооронд clamp хийж байна.
    final percent = maxValue <= 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Progress-ийн label болон мөнгөн дүн.
        _StatLine(
          label: label,
          value: '\$ ${value.toStringAsFixed(2)}',
          valueColor: color,
        ),

        const SizedBox(height: 8),

        // LinearProgressIndicator нь percent-ийн дагуу progress харуулна.
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 10,
            backgroundColor: const Color(0xFFEFF3F3),
            color: color,
          ),
        ),
      ],
    );
  }
}