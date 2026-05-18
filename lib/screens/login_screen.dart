import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'register_screen.dart';

// LoginScreen нь өмнө бүртгэлтэй хэрэглэгч нэвтрэх дэлгэц.
// Хэрэглэгч email болон password оруулаад Firebase Authentication ашиглан login хийнэ.
// Login амжилттай бол HomeScreen рүү шилжинэ.
class LoginScreen extends StatefulWidget {
  static const String routeName = '/login';

  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Email TextField-ийн controller.
  // Login хийх үед хэрэглэгчийн бичсэн email-ийг эндээс авна.
  final TextEditingController _emailController = TextEditingController();

  // Password TextField-ийн controller.
  // Login хийх үед хэрэглэгчийн бичсэн password-ийг эндээс авна.
  final TextEditingController _passwordController = TextEditingController();

  // Firebase login request явж байх үед loading төлөв хадгална.
  // true үед button дээр loading icon гарч, дахин дарахаас хамгаална.
  bool _isLoading = false;

  @override
  void dispose() {
    // Screen хаагдахад controller-уудаа цэвэрлэж байна.
    // TextEditingController нь resource ашигладаг тул dispose хийх нь зөв.
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  // Login form-ийн TextField-үүд ижил style-тай харагдах учраас
  // InputDecoration-ийг тусдаа method болгож өгсөн.
  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        color: Color(0xFF9A9A9A),
        fontSize: 15,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 20,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: Color(0xFF4F9A95),
          width: 1.3,
        ),
      ),
    );
  }

  // Хэрэглэгчид алдаа эсвэл амжилтын message харуулах жижиг method.
  // Snackbar ашиглаж доод хэсэгт богино мэдэгдэл харуулж байна.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Нэвтрэх button дарахад энэ method дуудагдана.
  // Эхлээд email/password хоосон эсэхийг шалгаад,
  // дараа нь Firebase Authentication дээр signInWithEmailAndPassword() функцыг дуудаж байна.
  Future<void> _login() async {
    // TextField-ээс email болон password утгуудыг авч байна.
    // trim() нь эхлэл, төгсгөлийн илүү space-ийг арилгана.
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    // Email эсвэл password хоосон байвал Firebase рүү request явуулахгүй.
    if (email.isEmpty || password.isEmpty) {
      _showMessage('Имэйл болон нууц үгээ оруулна уу');
      return;
    }

    // Login process эхэлж байгаа тул loading state асааж байна.
    setState(() {
      _isLoading = true;
    });

    try {
      // Firebase Authentication ашиглан email/password-аар нэвтэрч байна.
      // Email болон password зөв бол Firebase currentUser автоматаар set болно.
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Async ажиллагааны дараа screen одоо ч идэвхтэй байгаа эсэхийг шалгаж байна.
      // mounted false болсон үед context ашиглахгүй.
      if (!mounted) return;

      _showMessage('Нэвтрэлт амжилттай');

      // Login амжилттай бол HomeScreen рүү шилжүүлнэ.
      // pushReplacementNamed ашигласан тул back дарахад LoginScreen рүү буцахгүй.
      Navigator.pushReplacementNamed(
        context,
        HomeScreen.routeName,
      );
    } on FirebaseAuthException catch (e) {
      // Firebase Authentication-оос ирсэн алдааг code-оор нь ялгаж байна.
      // Ингэснээр хэрэглэгчид илүү ойлгомжтой message харуулна.
      if (!mounted) return;

      String message = 'Нэвтрэхэд алдаа гарлаа';

      if (e.code == 'invalid-email') {
        message = 'Имэйл хаяг буруу байна';
      } else if (e.code == 'invalid-credential') {
        message = 'Имэйл эсвэл нууц үг буруу байна';
      } else if (e.code == 'user-not-found') {
        message = 'Ийм хэрэглэгч олдсонгүй';
      } else if (e.code == 'wrong-password') {
        message = 'Нууц үг буруу байна';
      }

      _showMessage(message);
    } catch (e) {
      // FirebaseAuthException-оос бусад ерөнхий алдааг энд барьж байна.
      if (!mounted) return;

      _showMessage('Алдаа гарлаа: $e');
    } finally {
      // Login амжилттай болсон ч, алдаа гарсан ч loading state-ийг буцааж унтраана.
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),

      // SafeArea нь status bar, notch зэрэг системийн хэсэгтэй давхцахаас хамгаална.
      body: SafeArea(
        // Keyboard гарч ирэх эсвэл дэлгэц жижиг үед form доош scroll хийж харагдана.
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Дээд талын header хэсэг.
              // Gradient background, bubble decoration, welcome text болон illustration байрлаж байна.
              SizedBox(
                height: 390,
                width: double.infinity,
                child: Stack(
                  children: [
                    // Header-ийн үндсэн gradient background.
                    Container(
                      height: 300,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF53B3B0),
                            Color(0xFF3F8F8B),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.elliptical(240, 44),
                          bottomRight: Radius.elliptical(240, 44),
                        ),
                      ),
                    ),

                    // Зүүн дээд талын bubble decoration.
                    Positioned(
                      top: -40,
                      left: -90,
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          color: const Color(0xFF9ADFF0).withOpacity(0.75),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),

                    // Bubble decoration-ийн хоёр дахь давхарга.
                    Positioned(
                      top: -70,
                      left: 10,
                      child: Container(
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          color: const Color(0xFF69CAE2).withOpacity(0.55),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),

                    // Буцах товч.
                    // Onboarding эсвэл өмнөх screen рүү буцахад ашиглана.
                    Positioned(
                      top: 14,
                      left: 8,
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),

                    // Header дээрх welcome text.
                    const Positioned(
                      top: 120,
                      left: 0,
                      right: 0,
                      child: Column(
                        children: [
                          Text(
                            'Тавтай морилно уу !',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Header-ийн доод хэсэгт login illustration image харуулж байна.
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Image.asset(
                          'assets/images/login_illustration.png',
                          height: 180,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Login form-ийн үндсэн хэсэг.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  children: [
                    // Email оруулах талбар.
                    // keyboardType email тул mobile keyboard дээр email бичихэд тохиромжтой.
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration('Enter your email address'),
                    ),

                    const SizedBox(height: 18),

                    // Password оруулах талбар.
                    // obscureText true тул password нууж харагдана.
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: _inputDecoration('Enter your password'),
                    ),

                    const SizedBox(height: 40),

                    // Нэвтрэх button.
                    // Loading үед button идэвхгүй болж CircularProgressIndicator харуулна.
                    SizedBox(
                      width: double.infinity,
                      height: 72,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4D908C),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(36),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          'Нэвтрэх',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Register screen рүү шилжих хэсэг.
                    // Хэрвээ хэрэглэгч account-гүй бол эндээс бүртгүүлэх боломжтой.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 65),
                          child: Text(
                            'Бүртгэлгүй юу?',
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 18,
                            ),
                          ),
                        ),

                        // Бүртгүүлэх text дээр дарахад RegisterScreen route-ийг дуудаж байна.
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              RegisterScreen.routeName,
                            );
                          },
                          child: const Padding(
                            padding: EdgeInsets.only(top: 65),
                            child: Text(
                              'Бүртгүүлэх',
                              style: TextStyle(
                                color: Color(0xFF3E93BC),
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}