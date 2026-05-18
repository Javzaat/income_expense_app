import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/firebase_service.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// BillSuccessScreen нь төлбөр амжилттай төлөгдсөний дараа харагдах receipt дэлгэц.
// BillPaymentScreen эсвэл ConnectCardScreen-ээс receiptId arguments-аар ирнэ.
//
// Энэ screen дээр:
// 1. Receipt мэдээллийг Firestore-оос realtime уншина.
// 2. Төлбөрийн хэрэгсэл, төлөв, цаг, огноо, transaction number харуулна.
// 3. Transaction number copy хийх боломжтой.
// 4. Firestore дээр хадгалсан qrData-аар QR code үүсгэж харуулна.
// 5. Доод navigation-аар бусад screen рүү шилжих боломжтой.
class BillSuccessScreen extends StatelessWidget {
  static const String routeName = '/bill_success';

  const BillSuccessScreen({super.key});

  // Firestore receipt дээр хадгалсан paidAt timestamp-ийг цагийн текст болгож байна.
  // Жишээ: 08:15 AM
  //
  // paidAt нь serverTimestamp тул заримдаа эхний мөчид null байж болно.
  // Тийм үед "Одоо" гэж түр харуулна.
  String _formatTime(dynamic paidAt) {
    if (paidAt is Timestamp) {
      final dateTime = paidAt.toDate();

      int hour = dateTime.hour;
      final minute = dateTime.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';

      hour = hour % 12;
      if (hour == 0) hour = 12;

      return '$hour:$minute $period';
    }

    return 'Одоо';
  }

  // Firestore receipt дээр хадгалсан paidAt timestamp-ийг огнооны текст болгож байна.
  // Жишээ: May 10, 2026
  //
  // paidAt ирээгүй үед "Одоо" гэж түр харуулна.
  String _formatDate(dynamic paidAt) {
    if (paidAt is Timestamp) {
      final dateTime = paidAt.toDate();

      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      final month = months[dateTime.month - 1];
      final day = dateTime.day;
      final year = dateTime.year;

      return '$month $day, $year';
    }

    return 'Одоо';
  }

  @override
  Widget build(BuildContext context) {
    // Өмнөх screen-ээс дамжиж ирсэн receiptId-г авч байна.
    // Энэ id-г ашиглаж users/{uid}/receipts/{receiptId} document-ийг уншина.
    final receiptId = ModalRoute.of(context)?.settings.arguments as String?;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar болон device-ийн ирмэгтэй давхцахаас хамгаална.
      body: SafeArea(
        // receiptId байхгүй бол Firestore-оос receipt унших боломжгүй.
        child: receiptId == null
            ? const Center(
          child: Text('Receipt олдсонгүй'),
        )
            : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          // Receipt document-ийг realtime stream-ээр уншиж байна.
          // Receipt data update бол screen автоматаар шинэчлэгдэнэ.
          stream: FirebaseService.getReceiptStream(receiptId),
          builder: (context, snapshot) {
            // Firestore data уншигдаж байх үед loading indicator харуулна.
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF4D9791),
                ),
              );
            }

            // Receipt унших үед алдаа гарвал message харуулна.
            if (snapshot.hasError) {
              return const Center(
                child: Text('Receipt уншихад алдаа гарлаа'),
              );
            }

            // Receipt document-ийн data-г авч байна.
            final data = snapshot.data?.data();

            // Document байхгүй эсвэл data хоосон үед message харуулна.
            if (data == null) {
              return const Center(
                child: Text('Receipt data байхгүй байна'),
              );
            }

            // Receipt дээр хадгалсан bill title.
            final billTitle =
                data['billTitle']?.toString() ?? 'Youtube Premium';

            // Receipt дээр хадгалсан payment method.
            // Жишээ: Түрийвч, Дебит карт.
            final paymentMethod =
                data['paymentMethod']?.toString() ?? 'Дебит Карт';

            // Transaction number нь receipt-ийн давтагдашгүй дугаар шиг ашиглагдаж байна.
            final transactionNumber =
                data['transactionNumber']?.toString() ?? '';

            // QR code-д оруулах data.
            // FirebaseService.payBillAndSaveReceipt() method дотор үүсгэж хадгалсан.
            final qrData = data['qrData']?.toString() ?? receiptId;

            // Төлбөр төлөгдсөн timestamp.
            final paidAt = data['paidAt'];

            // paidAt timestamp-ийг UI дээр харуулах цаг, огноо болгон хувиргаж байна.
            final paidTime = _formatTime(paidAt);
            final paidDate = _formatDate(paidAt);

            // Receipt-ийн үндсэн amount.
            final amount = (data['amount'] is num)
                ? (data['amount'] as num).toDouble()
                : 0.0;

            // Receipt-ийн fee.
            final fee = (data['fee'] is num)
                ? (data['fee'] as num).toDouble()
                : 0.0;

            // Receipt-ийн total.
            // Firestore дээр total байвал шууд авна, байхгүй бол amount + fee гэж тооцно.
            final total = (data['total'] is num)
                ? (data['total'] as num).toDouble()
                : amount + fee;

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
                                  'Bill Payment',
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

                      // Доод талын цагаан receipt panel.
                      Positioned(
                        top: 170,
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding:
                          const EdgeInsets.fromLTRB(24, 20, 24, 0),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(28),
                              topRight: Radius.circular(28),
                            ),
                          ),

                          // Receipt content дэлгэцэнд багтахгүй үед scroll хийх боломжтой.
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                // Амжилтын title.
                                const Text(
                                  'Амжилттай Төлөгдлөө',
                                  style: TextStyle(
                                    color: Color(0xFF4D9791),
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                // Төлөгдсөн bill-ийн нэр.
                                Text(
                                  billTitle,
                                  style: const TextStyle(
                                    color: Color(0xFF777777),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),

                                const SizedBox(height: 12),

                                // Амжилттай төлөгдсөнийг илэрхийлэх check icon.
                                const CircleAvatar(
                                  radius: 17,
                                  backgroundColor: Color(0xFF4D9791),
                                  child: Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),

                                const SizedBox(height: 22),

                                // Receipt detail section title.
                                const Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Гүйлгээний дэлгэрэнгүй',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      color: Colors.black,
                                      size: 24,
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 14),

                                // Payment method row.
                                _ReceiptInfoRow(
                                  label: 'Төлбөрийн хэрэгсэл',
                                  value: paymentMethod,
                                ),

                                const SizedBox(height: 9),

                                // Payment status row.
                                const _ReceiptInfoRow(
                                  label: 'Төлөв',
                                  value: 'Хийгдсэн',
                                  valueColor: Color(0xFF4D9791),
                                ),

                                const SizedBox(height: 9),

                                // paidAt timestamp-ээс гаргасан цаг.
                                _ReceiptInfoRow(
                                  label: 'Цаг',
                                  value: paidTime,
                                ),

                                const SizedBox(height: 9),

                                // paidAt timestamp-ээс гаргасан огноо.
                                _ReceiptInfoRow(
                                  label: 'Огноо',
                                  value: paidDate,
                                ),

                                const SizedBox(height: 9),

                                // Transaction number.
                                // UI дээр урт дугаарыг богиносгож харуулна,
                                // харин copy хийх үед бүтэн transactionNumber copy болно.
                                _ReceiptInfoRow(
                                  label: 'Гүйлгээний дугаар',
                                  value: transactionNumber.length > 13
                                      ? '${transactionNumber.substring(0, 13)}...'
                                      : transactionNumber,
                                  showCopyIcon: true,
                                  copyValue: transactionNumber,
                                ),

                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),

                                // Үндсэн үнэ.
                                _ReceiptInfoRow(
                                  label: 'Үнэ',
                                  value:
                                  '\$ ${amount.toStringAsFixed(2)}',
                                ),

                                const SizedBox(height: 9),

                                // Хураамж.
                                _ReceiptInfoRow(
                                  label: 'Хураамж',
                                  value: '- \$ ${fee.toStringAsFixed(2)}',
                                ),

                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),

                                // Нийт дүн.
                                _ReceiptInfoRow(
                                  label: 'Нийт',
                                  value: '\$ ${total.toStringAsFixed(2)}',
                                  isBold: true,
                                ),

                                const SizedBox(height: 12),

                                // Firestore receipt дээр хадгалсан qrData-аар QR code гаргаж байна.
                                // qr_flutter package-ийн QrImageView widget ашигласан.
                                Container(
                                  width: 92,
                                  height: 92,
                                  color: Colors.white,
                                  child: QrImageView(
                                    data: qrData,
                                    version: QrVersions.auto,
                                    size: 92,
                                    backgroundColor: Colors.white,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Одоогоор Share Receipt button нь WalletScreen рүү буцааж байна.
                                // Дараа нь share package ашиглавал receipt share хийх logic нэмэх боломжтой.
                                SizedBox(
                                  width: double.infinity,
                                  height: 48,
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
                                        borderRadius:
                                        BorderRadius.circular(28),
                                      ),
                                      foregroundColor:
                                      const Color(0xFF4D9791),
                                    ),
                                    child: const Text(
                                      'Share Receipt',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Доод navigation bar.
                // Энэ screen payment/wallet flow-д хамаарах тул wallet icon active өнгөтэй байна.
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
            );
          },
        ),
      ),
    );
  }
}

// Receipt-ийн нэг мөрийн reusable widget.
// Label болон value-г хоёр талд нь байрлуулж харуулна.
//
// showCopyIcon true бол value-ийн хажууд copy icon гарна.
// copyValue өгөгдсөн бол тэр value clipboard руу copy болно.
// copyValue байхгүй бол дэлгэц дээр харагдаж байгаа value copy болно.
class _ReceiptInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool showCopyIcon;
  final bool isBold;
  final String? copyValue;

  const _ReceiptInfoRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.showCopyIcon = false,
    this.isBold = false,
    this.copyValue,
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
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
          ),
        ),

        // Баруун талын value болон optional copy icon.
        Row(
          children: [
            Text(
              value,
              style: TextStyle(
                color: valueColor ?? Colors.black,
                fontSize: 14,
                fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
              ),
            ),

            // showCopyIcon true үед copy icon нэмэгдэнэ.
            if (showCopyIcon) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () async {
                  // Clipboard дээр transaction number эсвэл өгсөн value-г хадгалж байна.
                  await Clipboard.setData(
                    ClipboardData(text: copyValue ?? value),
                  );

                  if (!context.mounted) return;

                  // Copy амжилттай болсон гэдгийг богино snackbar-аар харуулна.
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Гүйлгээний дугаар copied'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                },
                child: const Icon(
                  Icons.copy_rounded,
                  color: Color(0xFF4D9791),
                  size: 16,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}