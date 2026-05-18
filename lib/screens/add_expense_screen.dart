import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'notifications_screen.dart';
import 'pending_bills_screen.dart';

// AddExpenseScreen нэртэй боловч энэ app-ийн одоогийн logic дээр
// хэрэглэгчийн төлөх ёстой pending bill нэмэх screen болж ашиглагдаж байна.
//
// Энэ дэлгэц дээр хэрэглэгч:
// 1. Bill-ийн нэр оруулна.
// 2. Төлөх дүн оруулна.
// 3. Төлөх огноо сонгоно.
// 4. Firebase Firestore руу pending bill болгон хадгална.
class AddExpenseScreen extends StatefulWidget {
  static const String routeName = '/add_expense';

  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  // Bill-ийн нэр оруулах TextField-ийн controller.
  // Жишээ нь Netflix, Electricity, Rent гэх мэт нэрийг эндээс авна.
  final TextEditingController _titleController = TextEditingController();

  // Bill-ийн мөнгөн дүн оруулах controller.
  // Энэ field readOnly байгаа, доод keypad дээр дарсан тоонууд энд нэмэгдэнэ.
  final TextEditingController _amountController = TextEditingController();

  // Хэрэглэгчийн сонгосон төлөх огноо.
  // Анхны утга нь өнөөдрийн огноо байна.
  DateTime _selectedDate = DateTime.now();

  // Firebase рүү bill хадгалж байх үед loading төлөв барина.
  // true үед button дээр loading icon гарна.
  bool _isLoading = false;

  @override
  void dispose() {
    // Screen хаагдах үед controller-уудаа цэвэрлэж байна.
    // Энэ нь memory leak үүсэхээс сэргийлнэ.
    _titleController.dispose();
    _amountController.dispose();

    super.dispose();
  }

  // DateTime object-ийг Firestore-д хадгалах болон UI дээр харуулах string болгож байна.
  // Жишээ format: 2026-05-10
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  // Огноо сонгох calendar dialog нээдэг method.
  // Хэрэглэгч сонгосон огноог _selectedDate дээр хадгална.
  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    // Хэрэглэгч cancel хийвэл pickedDate null ирнэ.
    if (pickedDate == null) return;

    // Сонгосон огноог state-д хадгалж UI-г update хийж байна.
    setState(() {
      _selectedDate = pickedDate;
    });
  }

  // Snackbar ашиглаж хэрэглэгчид богино message харуулах method.
  // Validation error, Firebase error, амжилтын message-д ашиглана.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Доод keypad дээр тоо дарахад amount field дээр нэмэгдэнэ.
  // Жишээ нь 1 дараад 2 дарвал amountController дээр "12" болно.
  void _addNumber(String value) {
    setState(() {
      _amountController.text = _amountController.text + value;
    });
  }

  // Amount field дээр аравтын цэг нэмэх method.
  // Нэг amount дотор нэг л dot байх ёстой тул өмнө нь dot байгаа эсэхийг шалгаж байна.
  void _addDot() {
    if (_amountController.text.contains('.')) return;

    setState(() {
      if (_amountController.text.isEmpty) {
        // Хоосон үед шууд "." биш "0." гэж эхлүүлж байна.
        _amountController.text = '0.';
      } else {
        _amountController.text = '${_amountController.text}.';
      }
    });
  }

  // Amount field-ийн сүүлийн тэмдэгтийг устгах method.
  // Keypad дээрх backspace icon дээр дарахад дуудагдана.
  void _deleteNumber() {
    if (_amountController.text.isEmpty) return;

    setState(() {
      _amountController.text = _amountController.text.substring(
        0,
        _amountController.text.length - 1,
      );
    });
  }

  // Bill-ийн title-аас Firestore дээр хадгалах icon нэрийг сонгож байна.
  // Энэ icon string нь PendingBillsScreen дээр ямар icon харуулахыг ялгахад ашиглагдана.
  String _iconNameForTitle(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('youtube')) return 'youtube';
    if (lowerTitle.contains('netflix')) return 'netflix';
    if (lowerTitle.contains('spotify')) return 'spotify';
    if (lowerTitle.contains('electric')) return 'electricity';

    if (lowerTitle.contains('rent') || lowerTitle.contains('house')) {
      return 'home';
    }

    if (lowerTitle.contains('food')) return 'food';
    if (lowerTitle.contains('taxi')) return 'taxi';

    // Танигдахгүй нэр байвал ерөнхий bill icon гэж хадгална.
    return 'bill';
  }

  // Pending bill хадгалах үндсэн method.
  // "Pending bill нэмэх" button дээр дарахад энэ method дуудагдана.
  Future<void> _savePendingBill() async {
    // TextField-үүдээс хэрэглэгчийн оруулсан утгуудыг авч байна.
    final title = _titleController.text.trim();
    final amountText = _amountController.text.trim();

    // Bill нэр хоосон эсэхийг шалгаж байна.
    if (title.isEmpty) {
      _showMessage('Төлбөрийн нэр оруулна уу');
      return;
    }

    // Amount хоосон эсэхийг шалгаж байна.
    if (amountText.isEmpty) {
      _showMessage('Үнийн дүн оруулна уу');
      return;
    }

    // Amount string-ийг double болгоно.
    // Жишээ нь "48.00" -> 48.0
    final amount = double.tryParse(amountText);

    // Amount буруу format-тай эсвэл 0-оос бага/тэнцүү бол хадгалахгүй.
    if (amount == null || amount <= 0) {
      _showMessage('Үнийн дүн зөв оруулна уу');
      return;
    }

    // Firebase рүү хадгалах process эхэлж байгаа тул loading асааж байна.
    setState(() {
      _isLoading = true;
    });

    try {
      // FirebaseService.addBill() method-ийг дуудаж Firestore дээр pending bill нэмнэ.
      // Энэ үед balance-аас мөнгө хасахгүй, зөвхөн bills collection-д status: pending гэж хадгална.
      await FirebaseService.addBill(
        title: title,
        amount: amount,
        fee: 0.00,
        dueDate: _formatDate(_selectedDate),
        icon: _iconNameForTitle(title),
      );

      // Async ажиллагааны дараа screen одоо ч идэвхтэй байгаа эсэхийг шалгана.
      if (!mounted) return;

      _showMessage('Pending bill Firebase-д нэмэгдлээ');

      // Bill амжилттай нэмэгдсэний дараа PendingBillsScreen рүү буцааж шилжүүлнэ.
      // pushReplacementNamed ашигласан тул энэ form screen stack дээр үлдэхгүй.
      Navigator.pushReplacementNamed(
        context,
        PendingBillsScreen.routeName,
      );
    } catch (e) {
      // Firebase хадгалалтын үед гарсан алдааг хэрэглэгчид харуулна.
      if (!mounted) return;

      _showMessage('Хадгалахад алдаа гарлаа: $e');
    } finally {
      // Амжилттай ч бай, алдаатай ч бай loading state-ийг унтраана.
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Title field дээр бичиж байгаа нэрээс хамаарч form дотор preview icon сонгож байна.
  // Энэ нь зөвхөн UI preview-д ашиглагдана.
  IconData _iconForTitle(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('netflix')) return Icons.movie_rounded;
    if (lowerTitle.contains('youtube')) return Icons.play_arrow_rounded;
    if (lowerTitle.contains('food')) return Icons.restaurant_rounded;
    if (lowerTitle.contains('taxi')) return Icons.local_taxi_rounded;
    if (lowerTitle.contains('rent')) return Icons.home_rounded;
    if (lowerTitle.contains('electric')) return Icons.bolt_rounded;
    if (lowerTitle.contains('spotify')) return Icons.music_note_rounded;

    return Icons.receipt_long_rounded;
  }

  // Preview icon-ийн өнгийг title-аас хамаарч сонгож байна.
  // Netflix, YouTube, Spotify зэрэг танигдах нэрүүдэд өөр өнгө өгсөн.
  Color _iconColorForTitle(String title) {
    final lowerTitle = title.toLowerCase();

    if (lowerTitle.contains('netflix')) return const Color(0xFFE50914);
    if (lowerTitle.contains('youtube')) return const Color(0xFFFF0000);
    if (lowerTitle.contains('spotify')) return const Color(0xFF1DB954);

    return const Color(0xFF4D9791);
  }

  @override
  Widget build(BuildContext context) {
    // Хэрэглэгч title бичээгүй үед preview icon ерөнхий нэрээр ажиллана.
    // Title бичих үед onChanged дээр setState дуудагдаж icon шууд өөрчлөгдөнө.
    final previewTitle = _titleController.text.trim().isEmpty
        ? 'Төлбөрийн нэр'
        : _titleController.text.trim();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // Доод custom keypad байгаа тул keyboard гарч ирэх үед layout автоматаар шахагдахгүй байхаар false болгосон.
      resizeToAvoidBottomInset: false,

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  // Дээд талын gradient header background.
                  Container(
                    height: 285,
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
                  // Буцах button, title, notification/more icon байрлаж байна.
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
                              'Төлбөр нэмэх',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),

                        // More icon дээр дарахад NotificationsScreen рүү шилжиж байна.
                        // Одоогийн app-д энэ icon notification shortcut болж ашиглагдаж байна.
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

                  // Header доорх background fill.
                  Positioned(
                    top: 250,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      color: const Color(0xFFF4F4F4),
                    ),
                  ),

                  // Pending bill нэмэх form card.
                  Positioned(
                    top: 135,
                    left: 26,
                    right: 26,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Bill нэрийн label.
                          const Text(
                            'ТӨЛБӨРИЙН НЭР',
                            style: TextStyle(
                              color: Color(0xFF777777),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Bill title input.
                          // onChanged дээр setState хийж icon preview-г шинэчилж байна.
                          TextField(
                            controller: _titleController,
                            onChanged: (_) {
                              setState(() {});
                            },
                            decoration: InputDecoration(
                              hintText: 'Жишээ: Netflix, Electricity, Rent',
                              prefixIcon: Icon(
                                _iconForTitle(previewTitle),
                                color: _iconColorForTitle(previewTitle),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 16,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Color(0xFFDADADA),
                                  width: 1,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Color(0xFF4D9791),
                                  width: 1.2,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Amount label.
                          const Text(
                            'ҮНИЙН ДҮН',
                            style: TextStyle(
                              color: Color(0xFF777777),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Amount field.
                          // readOnly true тул системийн keyboard гарахгүй.
                          // Доод custom keypad-аар amount оруулна.
                          TextField(
                            controller: _amountController,
                            readOnly: true,
                            decoration: InputDecoration(
                              hintText: 'Жишээ: 48.00',
                              prefixText: '\$ ',
                              prefixStyle: const TextStyle(
                                color: Color(0xFF4D9791),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 16,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Color(0xFF4D9791),
                                  width: 1.2,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Color(0xFF4D9791),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Due date label.
                          const Text(
                            'ТӨЛӨХ ОГНОО',
                            style: TextStyle(
                              color: Color(0xFF777777),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Огноо сонгох хэсэг.
                          // Энэ container дээр дарахад showDatePicker dialog нээгдэнэ.
                          GestureDetector(
                            onTap: _pickDate,
                            child: Container(
                              height: 54,
                              padding:
                              const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFDADADA),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _formatDate(_selectedDate),
                                      style: const TextStyle(
                                        color: Color(0xFF666666),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_month_rounded,
                                    color: Color(0xFF777777),
                                    size: 24,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 22),

                          // Pending bill хадгалах button.
                          // Loading үед button дахин дарагдахгүй бөгөөд spinner харуулна.
                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed:
                              _isLoading ? null : _savePendingBill,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4D9791),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                width: 26,
                                height: 26,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.white,
                                ),
                              )
                                  : const Text(
                                'Pending bill нэмэх',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Доод custom keypad хэсэг.
            // Amount field readOnly байгаа тул хэрэглэгч энэ keypad-аар дүн оруулна.
            Container(
              color: const Color(0xFFE1E4EA),
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _KeypadRow(
                    keys: const ['1', '2\nA B C', '3\nD E F'],
                    onTap: _addNumber,
                  ),
                  const SizedBox(height: 6),
                  _KeypadRow(
                    keys: const ['4\nG H I', '5\nJ K L', '6\nM N O'],
                    onTap: _addNumber,
                  ),
                  const SizedBox(height: 6),
                  _KeypadRow(
                    keys: const ['7\nP Q R S', '8\nT U V', '9\nW X Y Z'],
                    onTap: _addNumber,
                  ),
                  const SizedBox(height: 6),

                  // Доод мөр: dot, zero, delete.
                  Row(
                    children: [
                      // Decimal point button.
                      Expanded(
                        child: GestureDetector(
                          onTap: _addDot,
                          child: const SizedBox(
                            height: 48,
                            child: Center(
                              child: Text(
                                '.',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Zero button.
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _addNumber('0'),
                          child: Container(
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFC7C7C7),
                                width: 0.7,
                              ),
                            ),
                            child: const Text(
                              '0',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 24,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Backspace button.
                      Expanded(
                        child: GestureDetector(
                          onTap: _deleteNumber,
                          child: const SizedBox(
                            height: 48,
                            child: Center(
                              child: Icon(
                                Icons.backspace_outlined,
                                color: Colors.black,
                                size: 24,
                              ),
                            ),
                          ),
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
    );
  }
}

// Keypad-ийн нэг мөрийг reusable widget болгосон.
// keys list доторх text-үүдээр 3 ширхэг button үүсгэнэ.
class _KeypadRow extends StatelessWidget {
  final List<String> keys;
  final void Function(String value) onTap;

  const _KeypadRow({
    required this.keys,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: keys.map((value) {
        // Жишээ нь "2\nA B C" гэсэн text байвал
        // эхний мөрөнд 2, хоёр дахь мөрөнд A B C гэж харуулна.
        final parts = value.split('\n');

        return Expanded(
          child: GestureDetector(
            // Button дээр дарахад зөвхөн эхний тоон утгыг amount field рүү нэмнэ.
            onTap: () => onTap(parts[0]),
            child: Container(
              height: 48,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: const Color(0xFFC7C7C7),
                  width: 0.7,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Гол тоон утга.
                  Text(
                    parts[0],
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                      height: 1.0,
                    ),
                  ),

                  // Доорх жижиг үсэгнүүд.
                  // Энэ нь phone keypad шиг харагдуулах visual detail.
                  if (parts.length > 1)
                    Text(
                      parts[1],
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        height: 1.0,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}