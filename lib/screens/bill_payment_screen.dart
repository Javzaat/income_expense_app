import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'bill_success_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// BillPaymentScreen нь төлбөрийг эцэслэн баталгаажуулах дэлгэц.
// BillDetailsScreen-ээс сонгосон bill болон payment method-ийн мэдээлэл arguments-аар ирнэ.
//
// Энэ screen дээр:
// 1. Хэрэглэгч яг ямар bill төлөхөө харна.
// 2. Ямар payment method ашиглаж байгаагаа харна.
// 3. Үнэ, хураамж, нийт дүнгээ шалгана.
// 4. "Баталгаажуулах" дарахад FirebaseService.payBillAndSaveReceipt() method дуудагдана.
//
// Хэрвээ deductFromWallet true бол wallet balance-аас мөнгө хасна.
// Хэрвээ deductFromWallet false бол debit card-аар төлсөн гэж үзээд wallet balance хасахгүй.
class BillPaymentScreen extends StatelessWidget {
  static const String routeName = '/bill_payment';

  const BillPaymentScreen({super.key});

  // Мөнгөн дүнг UI дээр нэг format-тай харуулах method.
  // Жишээ: 13.98 -> "$ 13.98"
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  // Bill-ийн нэрээс хамаарч дэлгэц дээр харуулах icon сонгож байна.
  // Энэ нь payment confirmation screen дээр bill-ийг илүү ойлгомжтой харагдуулна.
  IconData _billIcon(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('youtube')) return Icons.play_arrow_rounded;

    if (lowerTitle.contains('electricity') || lowerTitle.contains('electric')) {
      return Icons.bolt_rounded;
    }

    if (lowerTitle.contains('rent') || lowerTitle.contains('house')) {
      return Icons.home_rounded;
    }

    if (lowerTitle.contains('spotify')) return Icons.music_note_rounded;

    // Танигдахгүй bill бол ерөнхий receipt icon ашиглана.
    return Icons.receipt_long_rounded;
  }

  // Bill icon-ийн өнгийг title-аас хамаарч сонгож байна.
  Color _billIconColor(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('youtube')) return const Color(0xFFFF0000);
    if (lowerTitle.contains('spotify')) return const Color(0xFF1DB954);

    return const Color(0xFF4D9791);
  }

  // "Баталгаажуулах" button дарахад энэ method дуудагдана.
  //
  // Энэ method FirebaseService.payBillAndSaveReceipt() method-ийг дуудаж:
  // 1. Receipt үүсгэнэ.
  // 2. Transaction history-д expense нэмнэ.
  // 3. Bill status-ийг paid болгоно.
  // 4. deductFromWallet true бол wallet balance-аас мөнгө хасна.
  Future<void> _confirmPayment({
    required BuildContext context,
    required String billId,
    required String paymentMethod,
    required bool deductFromWallet,
  }) async {
    // billId байхгүй бол аль bill-ийг төлөх гэж байгааг мэдэх боломжгүй.
    // Тиймээс Firebase рүү хүсэлт явуулахгүйгээр message харуулна.
    if (billId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bill ID олдсонгүй. Pending bill-ээс дахин сонгоно уу.'),
        ),
      );
      return;
    }

    try {
      // Firebase service дээрх үндсэн bill payment method-ийг дуудаж байна.
      // paymentMethod нь receipt дээр харагдана.
      // deductFromWallet нь balance хасах эсэхийг шийднэ.
      final receiptId = await FirebaseService.payBillAndSaveReceipt(
        billId: billId,
        paymentMethod: paymentMethod,
        deductFromWallet: deductFromWallet,
      );

      // Async ажиллагааны дараа context ашиглахаас өмнө screen одоо ч идэвхтэй эсэхийг шалгана.
      if (!context.mounted) return;

      // receiptId null бол bill олдоогүй эсвэл payment process бүрэн хийгдээгүй гэсэн үг.
      if (receiptId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bill мэдээлэл олдсонгүй'),
          ),
        );
        return;
      }

      // Төлбөр амжилттай болсон message харуулна.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$paymentMethod ашиглан төлбөр амжилттай төлөгдлөө'),
        ),
      );

      // Receipt амжилттай үүссэн тул BillSuccessScreen рүү шилжүүлнэ.
      // receiptId-г arguments-аар дамжуулж, дараагийн screen дээр Firestore-оос receipt уншина.
      Navigator.pushReplacementNamed(
        context,
        BillSuccessScreen.routeName,
        arguments: receiptId,
      );
    } catch (e) {
      // FirebaseService дотор wallet balance хүрэлцэхгүй үед Exception шиддэг.
      // Жишээ: "Үлдэгдэл хүрэлцэхгүй байна"
      //
      // Exception: гэсэн үгийг авч хаяад хэрэглэгчид цэвэр message харуулж байна.
      if (!context.mounted) return;

      final message = e.toString().replaceAll('Exception: ', '');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // BillDetailsScreen эсвэл ConnectCardScreen-ээс ирсэн arguments-ийг авч байна.
    final args = ModalRoute.of(context)?.settings.arguments;

    // Default утгууд.
    // Arguments ирээгүй үед screen crash хийхгүй байхын тулд default өгсөн.
    String billId = '';
    String title = 'Bill';
    String date = 'Огноо байхгүй';
    double amount = 0.0;
    double fee = 0.0;
    String paymentMethod = 'Түрийвч';
    bool deductFromWallet = true;

    // Arguments Map хэлбэрээр ирсэн бол bill болон payment мэдээллийг уншина.
    if (args is Map<String, dynamic>) {
      billId = args['billId']?.toString() ?? '';
      title = args['title']?.toString() ?? title;
      date = args['date']?.toString() ?? date;
      paymentMethod = args['paymentMethod']?.toString() ?? 'Түрийвч';

      final amountValue = args['amount'];
      if (amountValue is num) {
        amount = amountValue.toDouble();
      }

      final feeValue = args['fee'];
      if (feeValue is num) {
        fee = feeValue.toDouble();
      }

      // deductFromWallet true бол wallet balance-аас хасна.
      // false бол debit card-аар төлсөн тул wallet balance хасахгүй.
      final deductValue = args['deductFromWallet'];
      if (deductValue is bool) {
        deductFromWallet = deductValue;
      }
    }

    // Нийт төлөх дүн.
    final total = amount + fee;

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

                  // Header-ийн title row.
                  // Буцах button, title, notification shortcut байрлаж байна.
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
                              'Төлбөр баталгаажуулах',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),

                        // More icon дээр дарахад NotificationsScreen рүү шилжинэ.
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              NotificationsScreen.routeName,
                            );
                          },
                          child: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.white,
                            size: 30,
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
                      padding: const EdgeInsets.fromLTRB(24, 34, 24, 0),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 2),

                          // Bill icon.
                          Container(
                            width: 72,
                            height: 72,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F5F5),
                              borderRadius: BorderRadius.circular(36),
                            ),
                            child: Icon(
                              _billIcon(title),
                              color: _billIconColor(title),
                              size: 42,
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Ямар bill-ийг ямар payment method-оор төлөх гэж байгааг харуулж байна.
                          Text.rich(
                            TextSpan(
                              children: [
                                const TextSpan(
                                  text: 'Та ',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 18,
                                    height: 1.35,
                                  ),
                                ),
                                TextSpan(
                                  text: title,
                                  style: const TextStyle(
                                    color: Color(0xFF4D9791),
                                    fontSize: 18,
                                    height: 1.35,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text:
                                  '\nтөлбөрийг $paymentMethod ашиглан төлнө',
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 18,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),

                          const SizedBox(height: 10),

                          // Pending bill-ийн due date.
                          Text(
                            date,
                            style: const TextStyle(
                              color: Color(0xFF777777),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Payment method-ийн тайлбар card.
                          // Wallet бол balance-аас хасагдана, debit card бол balance хасагдахгүй гэдгийг харуулна.
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF4F3),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  deductFromWallet
                                      ? Icons.account_balance_wallet_rounded
                                      : Icons.credit_card_rounded,
                                  color: const Color(0xFF4D9791),
                                  size: 26,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    deductFromWallet
                                        ? 'Wallet balance-аас хасагдана'
                                        : 'Debit card-аас төлөгдөнө. Wallet balance хасагдахгүй.',
                                    style: const TextStyle(
                                      color: Color(0xFF4D9791),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Үндсэн үнэ.
                          _PaymentAmountRow(
                            label: 'Үнэ',
                            value: _money(amount),
                          ),

                          const SizedBox(height: 14),

                          // Хураамж.
                          _PaymentAmountRow(
                            label: 'Хураамж',
                            value: _money(fee),
                          ),

                          const SizedBox(height: 18),
                          const Divider(),
                          const SizedBox(height: 18),

                          // Нийт төлөх дүн.
                          _PaymentAmountRow(
                            label: 'Нийт',
                            value: _money(total),
                            isBold: true,
                          ),

                          const Spacer(),

                          // Төлбөр баталгаажуулах button.
                          // Дарвал _confirmPayment method дуудагдаж Firebase дээр payment process хийгдэнэ.
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: ElevatedButton(
                              onPressed: () {
                                _confirmPayment(
                                  context: context,
                                  billId: billId,
                                  paymentMethod: paymentMethod,
                                  deductFromWallet: deductFromWallet,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4D9791),
                                foregroundColor: Colors.white,
                                elevation: 8,
                                shadowColor:
                                const Color(0xFF4D9791).withOpacity(0.35),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32),
                                ),
                              ),
                              child: const Text(
                                'Баталгаажуулах',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Доод navigation bar.
            // Энэ screen wallet/payment flow-д хамаарах тул wallet icon active байна.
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

// Payment confirmation дээрх amount row.
// Үнэ, хураамж, нийт гэсэн мөрүүдийг ижил UI-аар харуулахын тулд reusable widget болгосон.
class _PaymentAmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _PaymentAmountRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Зүүн талын label.
        Text(
          label,
          style: TextStyle(
            color: isBold ? Colors.black : const Color(0xFF777777),
            fontSize: 15,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),

        // Баруун талын мөнгөн дүн.
        Text(
          value,
          style: TextStyle(
            color: Colors.black,
            fontSize: 15,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}