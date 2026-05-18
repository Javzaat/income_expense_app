import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'bill_success_screen.dart';
import 'connect_wallet_screen.dart';
import 'home_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';
import 'wallet_screen.dart';

// ConnectCardScreen нь картын мэдээлэл оруулах дэлгэц.
//
// Энэ screen хоёр горимоор ажиллана:
// 1. topup mode
//    - WalletScreen дээрээс "Төлбөр" button дарахад орж ирнэ.
//    - Хэрэглэгч картын мэдээлэл болон цэнэглэх дүн оруулна.
//    - Firebase дээр transaction type: topup гэж хадгалаад wallet balance нэмнэ.
//
// 2. bill_payment mode
//    - BillDetailsScreen дээр "Дебит карт" сонгоод "Картаар төлөх" дарахад орж ирнэ.
//    - Хэрэглэгч картын мэдээллээ бөглөөд bill төлнө.
//    - Энэ үед wallet balance хасахгүй.
//    - Bill paid болж, receipt үүснэ.
class ConnectCardScreen extends StatefulWidget {
  static const String routeName = '/connect_card';

  const ConnectCardScreen({super.key});

  @override
  State<ConnectCardScreen> createState() => _ConnectCardScreenState();
}

class _ConnectCardScreenState extends State<ConnectCardScreen> {
  // Карт эзэмшигчийн нэр оруулах controller.
  final TextEditingController _nameController = TextEditingController();

  // Картын дугаар оруулах controller.
  final TextEditingController _cardNumberController = TextEditingController();

  // CVC код оруулах controller.
  final TextEditingController _cvcController = TextEditingController();

  // Картын дуусах хугацаа оруулах controller.
  final TextEditingController _expiryController = TextEditingController();

  // topup mode үед цэнэглэх дүн оруулна.
  // bill_payment mode үед bill-ийн нийт дүн автоматаар set болно.
  final TextEditingController _valueController = TextEditingController();

  // Firebase рүү хүсэлт явж байх үед loading төлөв хадгална.
  bool _isLoading = false;

  // build() олон удаа дуудагддаг учраас arguments-ийг нэг л удаа уншихын тулд ашиглаж байна.
  bool _didReadArguments = false;

  // Screen-ийн ажиллах горим.
  // topup        -> wallet цэнэглэх
  // bill_payment -> debit card-аар bill төлөх
  String _mode = 'topup';

  // bill_payment mode үед BillDetailsScreen-ээс ирсэн bill мэдээллүүдийг хадгална.
  String _billId = '';
  String _billTitle = '';
  String _billDate = '';
  double _billAmount = 0.0;
  double _billFee = 0.0;

  @override
  void dispose() {
    // Screen хаагдах үед бүх TextEditingController-уудаа цэвэрлэж байна.
    // Controller dispose хийхгүй бол хэрэггүй object memory-д үлдэх боломжтой.
    _nameController.dispose();
    _cardNumberController.dispose();
    _cvcController.dispose();
    _expiryController.dispose();
    _valueController.dispose();

    super.dispose();
  }

  // Route arguments-ийг нэг удаа унших method.
  //
  // Flutter дээр build() method олон удаа дуудагдаж болдог.
  // Хэрвээ arguments унших logic-ийг build дотор шууд бичвэл valueController-ийн text дахин дахин set болох эрсдэлтэй.
  // Тиймээс _didReadArguments ашиглаж зөвхөн эхний удаад уншиж байна.
  void _readArgumentsIfNeeded(BuildContext context) {
    if (_didReadArguments) return;

    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      // mode ирээгүй бол default topup гэж үзнэ.
      _mode = args['mode']?.toString() ?? 'topup';

      // bill_payment mode үед ашиглах bill data.
      _billId = args['billId']?.toString() ?? '';
      _billTitle = args['title']?.toString() ?? '';
      _billDate = args['date']?.toString() ?? '';

      final amountValue = args['amount'];
      if (amountValue is num) {
        _billAmount = amountValue.toDouble();
      }

      final feeValue = args['fee'];
      if (feeValue is num) {
        _billFee = feeValue.toDouble();
      }

      // Хэрвээ bill төлөх горимоор орж ирсэн бол value field дээр bill-ийн нийт дүнг автоматаар тавина.
      // Энэ үед хэрэглэгч дүнг өөрчлөхгүй, зөвхөн картын мэдээллээ бөглөнө.
      if (_mode == 'bill_payment') {
        final total = _billAmount + _billFee;
        _valueController.text = total.toStringAsFixed(2);
      }
    }

    _didReadArguments = true;
  }

  // Одоогийн screen bill төлөх горимд байгаа эсэхийг шалгах getter.
  bool get _isBillPaymentMode => _mode == 'bill_payment';

  // Header дээр харагдах title-ийг mode-оос хамаарч буцаана.
  String _screenTitle() {
    if (_isBillPaymentMode) {
      return 'Картаар төлөх';
    }

    return 'Түрийвч цэнэглэх';
  }

  // Form-ийн гарчгийг mode-оос хамаарч өөрчилж байна.
  String _formTitle() {
    if (_isBillPaymentMode) {
      return 'Төлбөр төлөх картын мэдээлэл';
    }

    return 'Картны мэдээллээ нэмэх';
  }

  // Form-ийн тайлбар текст.
  // bill_payment үед ямар bill төлөх гэж байгааг хэрэглэгчид тодорхой харуулна.
  String _descriptionText() {
    if (_isBillPaymentMode) {
      return 'Энэ картын мэдээллээр $_billTitle төлбөрийг төлнө.';
    }

    return 'Энд холбох карт нь зөвхөн таны нэр дээр\nбайх ёстой.';
  }

  // Submit button-ийн текстийг mode-оос хамаарч сонгож байна.
  String _buttonText() {
    if (_isBillPaymentMode) {
      return 'КАРТААР ТӨЛӨХ';
    }

    return 'ИЛГЭЭХ';
  }

  // Картын preview дээр харагдах эзэмшигчийн нэр.
  // Хэрэглэгч нэр бичээгүй үед default CARD HOLDER гэж харуулна.
  String _previewName() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      return 'CARD HOLDER';
    }

    return name.toUpperCase();
  }

  // Картын preview дээр харагдах дуусах хугацаа.
  String _previewExpiry() {
    final expiry = _expiryController.text.trim();

    if (expiry.isEmpty) {
      return 'MM/YY';
    }

    return expiry;
  }

  // Картын дугаарыг preview дээр 4 оронтой бүлгүүдээр харуулах method.
  // Жишээ: 1234567812345678 -> 1234   5678   1234   5678
  String _previewCardNumber() {
    final raw = _cardNumberController.text.replaceAll(' ', '').trim();

    if (raw.isEmpty) {
      return '••••   ••••   ••••   ••••';
    }

    final buffer = StringBuffer();

    for (int i = 0; i < raw.length; i++) {
      buffer.write(raw[i]);

      if ((i + 1) % 4 == 0 && i != raw.length - 1) {
        buffer.write('   ');
      }
    }

    return buffer.toString();
  }

  // Value field дээр бичигдсэн дүнг double болгож авах method.
  // topup үед wallet-д нэмэх дүн болно.
  // bill_payment үед bill-ийн total дүн байна.
  double _enteredAmount() {
    final amount = double.tryParse(_valueController.text.trim());
    return amount ?? 0.0;
  }

  // Картын form-ийн validation.
  // Submit хийхээс өмнө бүх шаардлагатай мэдээлэл зөв эсэхийг шалгана.
  bool _isValidCardData() {
    final name = _nameController.text.trim();
    final cardNumber = _cardNumberController.text.replaceAll(' ', '').trim();
    final cvc = _cvcController.text.trim();
    final expiry = _expiryController.text.trim();
    final amount = _enteredAmount();

    if (name.isEmpty) {
      _showMessage('Карт эзэмшигчийн нэр оруулна уу');
      return false;
    }

    // Demo app тул картын дугаарыг хамгийн багадаа 12 оронтой гэж энгийнээр шалгаж байна.
    if (cardNumber.length < 12) {
      _showMessage('Картын дугаараа зөв оруулна уу');
      return false;
    }

    if (cvc.length < 3) {
      _showMessage('CVC кодоо зөв оруулна уу');
      return false;
    }

    if (expiry.isEmpty) {
      _showMessage('Дуусах хугацаа оруулна уу. Жишээ: 12/28');
      return false;
    }

    // topup mode үед хэрэглэгч цэнэглэх дүнгээ өөрөө оруулах ёстой.
    // Харин bill_payment mode үед total автоматаар ирдэг тул энд topup үед л шалгаж байна.
    if (!_isBillPaymentMode && amount <= 0) {
      _showMessage('Цэнэглэх дүнгээ зөв оруулна уу');
      return false;
    }

    // bill_payment mode үед billId заавал байх ёстой.
    // billId байхгүй бол Firestore дээр аль bill-ийг paid болгохоо мэдэхгүй.
    if (_isBillPaymentMode && _billId.isEmpty) {
      _showMessage('Bill ID олдсонгүй. Pending bill-ээс дахин сонгоно уу.');
      return false;
    }

    return true;
  }

  // Snackbar-аар богино message харуулах method.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Submit button дарахад дуудагдах үндсэн method.
  //
  // Mode-оос хамаарч хоёр өөр logic ажиллана:
  // 1. bill_payment mode:
  //    - payBillAndSaveReceipt() method дуудаж debit card-аар bill төлнө.
  //    - deductFromWallet false тул wallet balance хасагдахгүй.
  //
  // 2. topup mode:
  //    - addTransaction() method дуудаж wallet topup transaction үүсгэнэ.
  //    - type topup тул FirebaseService дээр balance нэмэгдэнэ.
  Future<void> _submit(BuildContext context) async {
    if (!_isValidCardData()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      if (_isBillPaymentMode) {
        // Debit card-аар bill төлөх logic.
        // Wallet balance хасахгүй, харин bill paid болж receipt үүснэ.
        final receiptId = await FirebaseService.payBillAndSaveReceipt(
          billId: _billId,
          paymentMethod: 'Дебит карт',
          deductFromWallet: false,
        );

        if (!context.mounted) return;

        if (receiptId == null) {
          _showMessage('Bill мэдээлэл олдсонгүй');
          return;
        }

        _showMessage('Дебит картаар төлбөр амжилттай төлөгдлөө');

        // Receipt үүссэний дараа success screen рүү receiptId дамжуулж шилжинэ.
        Navigator.pushReplacementNamed(
          context,
          BillSuccessScreen.routeName,
          arguments: receiptId,
        );
      } else {
        // Wallet top up logic.
        // Картын мэдээллээр wallet-д мөнгө нэмсэн гэж transaction үүсгэнэ.
        final amount = _enteredAmount();

        await FirebaseService.addTransaction(
          title: 'Wallet Top Up',
          type: 'topup',
          amount: amount,
          note:
          'Wallet charged from card. Holder: ${_nameController.text.trim()}, Card: ${_previewCardNumber()}',
        );

        if (!context.mounted) return;

        _showMessage('\$ ${amount.toStringAsFixed(2)} амжилттай цэнэглэгдлээ');

        // Top up амжилттай бол WalletScreen рүү буцаана.
        Navigator.pushReplacementNamed(
          context,
          WalletScreen.routeName,
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      _showMessage('Үйлдэл хийхэд алдаа гарлаа: $e');
    } finally {
      // Амжилттай болсон ч, алдаа гарсан ч loading state-ийг буцааж унтраана.
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Картын preview-г шинэчлэхэд ашиглана.
  // Нэр, картын дугаар, expiry бичих үед setState хийж preview card-ийг update хийдэг.
  void _refreshPreview() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Route arguments-ийг зөвхөн нэг удаа уншиж mode болон bill data-г тохируулна.
    _readArgumentsIfNeeded(context);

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
                  // Буцах button, title, notification icon байрлана.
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

                        // Screen title нь mode-оос хамаарч өөр байна.
                        Expanded(
                          child: Center(
                            child: Text(
                              _screenTitle(),
                              style: const TextStyle(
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
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(28),
                          topRight: Radius.circular(28),
                        ),
                      ),

                      // Form content урт болохоор scroll боломжтой болгосон.
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 110),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // topup mode үед Card / Account tab харагдана.
                            // bill_payment mode үед энэ tab хэрэггүй учраас нуусан.
                            if (!_isBillPaymentMode)
                              Container(
                                height: 48,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F3F3),
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  children: [
                                    // Cards tab active.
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
                                          'Картууд',
                                          style: TextStyle(
                                            color: Color(0xFF666666),
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Account tab дээр дарахад ConnectWalletScreen рүү шилжинэ.
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.pushReplacementNamed(
                                            context,
                                            ConnectWalletScreen.routeName,
                                          );
                                        },
                                        child: Container(
                                          height: double.infinity,
                                          alignment: Alignment.center,
                                          child: const Text(
                                            'Аккаунт',
                                            style: TextStyle(
                                              color: Color(0xFF777777),
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // bill_payment mode үед ямар bill төлөх гэж байгааг тусдаа card-аар харуулна.
                            if (_isBillPaymentMode)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAF4F3),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Төлөх bill',
                                      style: TextStyle(
                                        color: Color(0xFF4D9791),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _billTitle,
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Огноо: $_billDate',
                                      style: const TextStyle(
                                        color: Color(0xFF777777),
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Нийт: \$ ${(_billAmount + _billFee).toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: Color(0xFF4D9791),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            const SizedBox(height: 26),

                            // Картын preview.
                            // Хэрэглэгч нэр, дугаар, expiry бичих үед шууд өөрчлөгдөж харагдана.
                            Center(
                              child: Container(
                                height: 205,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF168C89),
                                      Color(0xFF0AB7AD),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF0D8E89)
                                          .withOpacity(0.25),
                                      blurRadius: 16,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  children: [
                                    // Картын background дээрх decorative circle.
                                    Positioned(
                                      bottom: -70,
                                      right: -20,
                                      child: Container(
                                        width: 260,
                                        height: 260,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color:
                                            Colors.white.withOpacity(0.10),
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                    ),

                                    Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                'Debit\nCard',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.3,
                                                ),
                                              ),
                                              Text(
                                                'Mono',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: 28),

                                          const Icon(
                                            Icons.credit_card,
                                            color: Colors.white70,
                                            size: 28,
                                          ),

                                          const Spacer(),

                                          // Preview card number.
                                          Text(
                                            _previewCardNumber(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              letterSpacing: 1.2,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),

                                          const SizedBox(height: 16),

                                          // Preview card holder name болон expiry.
                                          Row(
                                            mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _previewName(),
                                                  maxLines: 1,
                                                  overflow:
                                                  TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 14,
                                                    letterSpacing: 1,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Text(
                                                _previewExpiry(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 22),

                            // Form title.
                            Text(
                              _formTitle(),
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Form description.
                            Text(
                              _descriptionText(),
                              style: const TextStyle(
                                color: Color(0xFF777777),
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),

                            const SizedBox(height: 14),

                            // Карт эзэмшигчийн нэр.
                            _CardInput(
                              controller: _nameController,
                              hint: 'Карт эзэмшигчийн нэр',
                              fullWidth: true,
                              onChanged: (_) => _refreshPreview(),
                            ),

                            const SizedBox(height: 12),

                            Row(
                              children: [
                                // Картын дугаар.
                                Expanded(
                                  child: _CardInput(
                                    controller: _cardNumberController,
                                    hint: 'КАРТЫН ДУГААР',
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => _refreshPreview(),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // CVC код.
                                Expanded(
                                  child: _CardInput(
                                    controller: _cvcController,
                                    hint: 'CVC',
                                    keyboardType: TextInputType.number,
                                    obscureText: true,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 12),

                            Row(
                              children: [
                                // Картын дуусах хугацаа.
                                Expanded(
                                  child: _CardInput(
                                    controller: _expiryController,
                                    hint: 'MM/YY',
                                    keyboardType: TextInputType.datetime,
                                    onChanged: (_) => _refreshPreview(),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // Value field.
                                // topup mode үед хэрэглэгч өөрөө бичнэ.
                                // bill_payment mode үед disabled бөгөөд bill total автоматаар харагдана.
                                Expanded(
                                  child: _CardInput(
                                    controller: _valueController,
                                    hint: 'Value \$',
                                    enabled: !_isBillPaymentMode,
                                    keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Submit button.
                            // Mode-оос хамаарч wallet topup эсвэл debit card bill payment хийнэ.
                            SizedBox(
                              width: double.infinity,
                              height: 60,
                              child: OutlinedButton(
                                onPressed:
                                _isLoading ? null : () => _submit(context),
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
                                child: _isLoading
                                    ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: Color(0xFF4D9791),
                                  ),
                                )
                                    : Text(
                                  _buttonText(),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),
                          ],
                        ),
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

// Картын мэдээлэл оруулах TextField-ийн reusable widget.
// Нэр, картын дугаар, CVC, expiry, value input бүгд ижил style-тай байх тул тусад нь гаргасан.
class _CardInput extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool fullWidth;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final void Function(String value)? onChanged;

  const _CardInput({
    required this.controller,
    required this.hint,
    this.fullWidth = false,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      width: fullWidth ? double.infinity : null,
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        enabled: enabled,
        keyboardType: keyboardType,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: Color(0xFF888888),
            fontSize: 13,
          ),

          // Field disabled үед харагдах border.
          // bill_payment mode үед value field disabled байдаг.
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: Color(0xFF4D9791),
              width: 1,
            ),
          ),

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: Color(0xFF4D9791),
              width: 1,
            ),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(
              color: Color(0xFF4D9791),
              width: 1.4,
            ),
          ),
        ),
      ),
    );
  }
}