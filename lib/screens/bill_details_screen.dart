import 'package:flutter/material.dart';

import 'bill_payment_screen.dart';
import 'connect_card_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// BillDetailsScreen нь pending bill дээр "Төлөх" дарахад нээгддэг дэлгэрэнгүй дэлгэц.
// Энэ screen дээр bill-ийн нэр, огноо, үнэ, хураамж, нийт дүн харагдана.
// Мөн хэрэглэгч төлбөрөө "Дебит карт" эсвэл "Түрийвч"-ээр төлөхөө сонгоно.
class BillDetailsScreen extends StatefulWidget {
  static const String routeName = '/bill_details';

  const BillDetailsScreen({super.key});

  @override
  State<BillDetailsScreen> createState() => _BillDetailsScreenState();
}

class _BillDetailsScreenState extends State<BillDetailsScreen> {
  // Одоогоор сонгогдсон төлбөрийн хэрэгслийг хадгалж байна.
  // Default утга нь wallet, өөрөөр хэлбэл анх дэлгэц нээгдэхэд "Түрийвч" сонгогдсон байна.
  //
  // Боломжит утгууд:
  // wallet      -> wallet balance-аас шууд төлнө
  // debit_card  -> картын мэдээлэл бөглөөд төлнө
  String _selectedPaymentMethod = 'wallet';

  // Bill-ийн нэрээс хамаарч дэлгэц дээр харуулах icon сонгож байна.
  // Жишээ нь Youtube бол play icon, electricity бол bolt icon гарна.
  IconData _billIcon(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('youtube')) {
      return Icons.play_arrow_rounded;
    }

    if (lowerTitle.contains('electricity') || lowerTitle.contains('electric')) {
      return Icons.bolt_rounded;
    }

    if (lowerTitle.contains('rent') || lowerTitle.contains('house')) {
      return Icons.home_rounded;
    }

    if (lowerTitle.contains('spotify')) {
      return Icons.music_note_rounded;
    }

    // Танигдахгүй bill нэр байвал ерөнхий receipt icon харуулна.
    return Icons.receipt_long_rounded;
  }

  // Bill icon-ийн өнгийг title-аас хамаарч сонгож байна.
  // Youtube, Spotify зэрэг танигдах service-д өөр өнгө өгсөн.
  Color _billIconColor(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('youtube')) {
      return const Color(0xFFFF0000);
    }

    if (lowerTitle.contains('spotify')) {
      return const Color(0xFF1DB954);
    }

    return const Color(0xFF4D9791);
  }

  // Мөнгөн дүнг UI дээр нэг format-тай харуулах method.
  // Жишээ: 11.99 -> "$ 11.99"
  String _money(double value) {
    return '\$ ${value.toStringAsFixed(2)}';
  }

  // Доод талын "Картаар төлөх" эсвэл "Түрийвчээр төлөх" button дарахад энэ method дуудагдана.
  // Сонгосон payment method-оос хамаарч өөр screen рүү шилжүүлнэ.
  void _goToPayment({
    required BuildContext context,
    required String billId,
    required String title,
    required String date,
    required double amount,
    required double fee,
  }) {
    // billId хоосон бол Firestore дээр яг аль bill-ийг update хийхээ мэдэхгүй.
    // Тиймээс payment process эхлүүлэхгүйгээр message харуулж байна.
    if (billId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bill ID олдсонгүй. Pending bill-ээс дахин сонгоно уу.',
          ),
        ),
      );
      return;
    }

    // Дараагийн screen рүү дамжуулах нийтлэг bill мэдээллүүд.
    // Энэ data-г BillPaymentScreen эсвэл ConnectCardScreen дээр ашиглана.
    final arguments = {
      'billId': billId,
      'title': title,
      'date': date,
      'amount': amount,
      'fee': fee,
    };

    // Хэрвээ хэрэглэгч "Дебит карт" сонгосон бол ConnectCardScreen рүү явна.
    // Тэнд картын мэдээлэл бөглөөд bill payment хийх боломжтой.
    if (_selectedPaymentMethod == 'debit_card') {
      Navigator.pushNamed(
        context,
        ConnectCardScreen.routeName,
        arguments: {
          ...arguments,

          // mode нь ConnectCardScreen дээр ямар зорилгоор орж ирснийг ялгана.
          // bill_payment байвал top up биш, bill төлөх flow гэж ойлгоно.
          'mode': 'bill_payment',

          // Receipt дээр харагдах payment method.
          'paymentMethod': 'Дебит карт',
        },
      );
    } else {
      // Хэрвээ хэрэглэгч "Түрийвч" сонгосон бол шууд BillPaymentScreen рүү явна.
      // Тэнд confirm дарахад wallet balance-аас мөнгө хасагдана.
      Navigator.pushNamed(
        context,
        BillPaymentScreen.routeName,
        arguments: {
          ...arguments,
          'paymentMethod': 'Түрийвч',

          // true гэсэн нь wallet balance-аас total дүнг хасна гэсэн утгатай.
          'deductFromWallet': true,
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // PendingBillsScreen-ээс дамжуулсан bill data-г авч байна.
    final args = ModalRoute.of(context)?.settings.arguments;

    // Default утгууд.
    // Хэрвээ arguments ирээгүй үед screen crash хийхгүй байхын тулд default утга өгсөн.
    String billId = '';
    String title = 'Youtube Premium';
    String date = 'Feb 28, 2022';
    double amount = 11.99;
    double fee = 1.99;

    // arguments Map хэлбэртэй ирсэн бол доторх bill data-г уншина.
    if (args is Map<String, dynamic>) {
      billId = args['billId']?.toString() ?? '';
      title = args['title']?.toString() ?? title;
      date = args['date']?.toString() ?? date;

      final amountValue = args['amount'];
      if (amountValue is num) {
        amount = amountValue.toDouble();
      }

      final feeValue = args['fee'];
      if (feeValue is num) {
        fee = feeValue.toDouble();
      }
    }

    // Нийт төлөх дүнг amount + fee гэж тооцоолж байна.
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
                  // Буцах button, title, notification shortcut байрлана.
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
                              'Төлбөрийн дэлгэрэнгүй',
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Bill-ийн icon, title, due date хэсэг.
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F5F5),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Icon(
                                  _billIcon(title),
                                  color: _billIconColor(title),
                                  size: 36,
                                ),
                              ),

                              const SizedBox(width: 16),

                              // Bill title урт байвал ellipsis (...) болгож тасална.
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      date,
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

                          const SizedBox(height: 42),

                          // Bill-ийн үндсэн үнэ.
                          _AmountRow(
                            label: 'Үнэ',
                            value: _money(amount),
                          ),

                          const SizedBox(height: 14),

                          // Bill-ийн хураамж.
                          _AmountRow(
                            label: 'Хураамж',
                            value: _money(fee),
                          ),

                          const SizedBox(height: 18),
                          const Divider(),
                          const SizedBox(height: 18),

                          // Нийт төлөх дүн.
                          _AmountRow(
                            label: 'Нийт',
                            value: _money(total),
                            isBold: true,
                          ),

                          const SizedBox(height: 36),

                          const Text(
                            'Төлбөрийн хэрэгслээ сонго',
                            style: TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Дебит карт сонгох card.
                          // Дарвал _selectedPaymentMethod = debit_card болж UI update хийнэ.
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedPaymentMethod = 'debit_card';
                              });
                            },
                            child: _PaymentMethodCard(
                              icon: Icons.credit_card_rounded,
                              title: 'Дебит карт',
                              subtitle: 'Картын мэдээлэл бөглөж төлнө',
                              isSelected:
                              _selectedPaymentMethod == 'debit_card',
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Түрийвч сонгох card.
                          // Дарвал _selectedPaymentMethod = wallet болно.
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedPaymentMethod = 'wallet';
                              });
                            },
                            child: _PaymentMethodCard(
                              icon: Icons.account_balance_wallet_rounded,
                              title: 'Түрийвч',
                              subtitle: 'Wallet balance-аас шууд төлнө',
                              isSelected: _selectedPaymentMethod == 'wallet',
                            ),
                          ),

                          const Spacer(),

                          // Сонгосон төлбөрийн хэрэгслээр цааш үргэлжлүүлэх button.
                          SizedBox(
                            width: double.infinity,
                            height: 60,
                            child: ElevatedButton(
                              onPressed: () {
                                _goToPayment(
                                  context: context,
                                  billId: billId,
                                  title: title,
                                  date: date,
                                  amount: amount,
                                  fee: fee,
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

                              // Button text нь сонгосон payment method-оос хамаарч өөрчлөгдөнө.
                              child: Text(
                                _selectedPaymentMethod == 'debit_card'
                                    ? 'Картаар төлөх'
                                    : 'Түрийвчээр төлөх',
                                style: const TextStyle(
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

                  // Wallet flow active тул wallet icon ногоон байна.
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

// Үнэ, хураамж, нийт гэсэн amount row-уудыг нэг UI-аар харуулах widget.
// isBold true үед "Нийт" мөрийг илүү тод харагдуулна.
class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _AmountRow({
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

        // Баруун талын amount.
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

// Төлбөрийн хэрэгсэл сонгох card.
// Дебит карт болон Түрийвч хоёр ижил UI-тай тул reusable widget болгосон.
class _PaymentMethodCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;

  const _PaymentMethodCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        // Сонгогдсон card ногоондуу background-тай.
        color: isSelected ? const Color(0xFFEAF4F3) : const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(18),

        // Сонгогдсон card дээр border гаргаж ялгаж байна.
        border: Border.all(
          color: isSelected ? const Color(0xFF4D9791) : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          // Зүүн талын payment method icon.
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white,
            child: Icon(
              icon,
              color: isSelected ? const Color(0xFF4D9791) : Colors.grey,
              size: 30,
            ),
          ),

          const SizedBox(width: 16),

          // Payment method-ийн title болон subtitle.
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
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isSelected
                        ? const Color(0xFF4D9791)
                        : const Color(0xFF999999),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          // Сонгогдсон эсэхийг radio icon-оор харуулж байна.
          Icon(
            isSelected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isSelected ? const Color(0xFF4D9791) : Colors.grey,
            size: 23,
          ),
        ],
      ),
    );
  }
}