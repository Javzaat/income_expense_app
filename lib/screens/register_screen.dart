import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import 'login_screen.dart';

// RegisterScreen нь шинэ хэрэглэгч бүртгүүлэх дэлгэц.
// Хэрэглэгч нэр, имэйл, нууц үг оруулсны дараа Firebase Authentication дээр account үүсгэнэ.
// Дараа нь тухайн хэрэглэгчийн нэмэлт profile мэдээллийг Firestore дээр хадгална.
class RegisterScreen extends StatefulWidget {
  static const String routeName = '/register';

  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Нэр оруулах TextField-ийн controller.
  // Controller ашигласнаар TextField дээр бичсэн утгыг _register() method дотор авч ашиглана.
  final TextEditingController _nameController = TextEditingController();

  // Имэйл оруулах TextField-ийн controller.
  final TextEditingController _emailController = TextEditingController();

  // Нууц үг оруулах TextField-ийн controller.
  final TextEditingController _passwordController = TextEditingController();

  // Нууц үг давтан оруулах TextField-ийн controller.
  // Үүнийг password-той харьцуулж адилхан эсэхийг шалгана.
  final TextEditingController _confirmPasswordController =
  TextEditingController();

  // Firebase рүү register request явж байх үед loading төлөв хадгална.
  // true үед button дээр loading icon гарч, button дахин дарагдахгүй.
  bool _isLoading = false;

  @override
  void dispose() {
    // Screen хаагдах үед controller-уудаа dispose хийж байна.
    // Энэ нь memory leak үүсэхээс сэргийлдэг зөв дадал.
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  // TextField бүр ижил хэлбэртэй харагдах учраас decoration-ийг тусдаа method болгосон.
  // Ингэснээр form field-ийн style давхардахгүй, нэг газраас засах боломжтой.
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

  // Snackbar message харуулах жижиг туслах method.
  // Validation алдаа, Firebase алдаа, амжилтын мэдээллийг хэрэглэгчид ингэж харуулж байна.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Бүртгүүлэх товч дарахад энэ method дуудагдана.
  // Эхлээд input-уудыг шалгаад, дараа нь Firebase Auth дээр user үүсгэнэ.
  // User үүссэний дараа Firestore дээр profile document үүсгэж байна.
  Future<void> _register() async {
    // TextField-үүд дээр бичсэн утгыг авч байна.
    // trim() нь эхлэл болон төгсгөлийн илүү хоосон зайг арилгана.
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    // Хоосон талбар байгаа эсэхийг шалгаж байна.
    // Хоосон байвал Firebase рүү хүсэлт явуулахгүй.
    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showMessage('Бүх талбарыг бөглөнө үү');
      return;
    }

    // Password болон confirm password адилхан эсэхийг шалгаж байна.
    if (password != confirmPassword) {
      _showMessage('Нууц үг таарахгүй байна');
      return;
    }

    // Firebase password хамгийн багадаа 6 тэмдэгт байхыг шаарддаг.
    // Үүнийг client талд шалгаж хэрэглэгчид ойлгомжтой message харуулж байна.
    if (password.length < 6) {
      _showMessage('Нууц үг хамгийн багадаа 6 тэмдэгт байх ёстой');
      return;
    }

    // Register process эхэлж байгаа тул loading state асааж байна.
    setState(() {
      _isLoading = true;
    });

    try {
      // Firebase Authentication дээр email/password ашиглан шинэ account үүсгэж байна.
      // Амжилттай бол credential дотор үүссэн user-ийн мэдээлэл ирнэ.
      final credential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Firebase Auth user дээр displayName хадгалж байна.
      // Энэ нь Auth profile талд хэрэглэгчийн нэрийг хадгалах жижиг нэмэлт тохиргоо.
      await credential.user?.updateDisplayName(name);

      // Шинэ user-ийн uid-г авч байна.
      // Энэ uid-г Firestore дээр users/{uid} document-ийн id болгон ашиглана.
      final uid = credential.user?.uid;

      // Firebase Auth дээр account үүссэний дараа Firestore дээр user profile үүсгэж байна.
      // Auth нь login/register-ийг хариуцна.
      // Firestore нь name, email, balance зэрэг app-д хэрэгтэй нэмэлт мэдээллийг хадгална.
      if (uid != null) {
        await FirebaseService.createUserProfile(
          uid: uid,
          name: name,
          email: email,
        );
      }

      // Async process дууссаны дараа widget одоо ч дэлгэц дээр байгаа эсэхийг шалгана.
      // mounted false байвал context ашиглаж болохгүй.
      if (!mounted) return;

      _showMessage('Бүртгэл амжилттай үүслээ');

      // Бүртгэл амжилттай болсны дараа Login screen рүү шилжүүлж байна.
      // pushReplacementNamed ашигласан тул Register screen stack дээр үлдэхгүй.
      Navigator.pushReplacementNamed(
        context,
        LoginScreen.routeName,
      );
    } on FirebaseAuthException catch (e) {
      // Firebase Authentication-оос ирсэн алдааг code-аар нь ялгаж message харуулж байна.
      // Ингэснээр хэрэглэгчид шууд ойлгомжтой алдаа гарна.
      if (!mounted) return;

      String message = 'Бүртгэл үүсгэхэд алдаа гарлаа';

      if (e.code == 'email-already-in-use') {
        message = 'Энэ имэйл бүртгэлтэй байна';
      } else if (e.code == 'invalid-email') {
        message = 'Имэйл хаяг буруу байна';
      } else if (e.code == 'weak-password') {
        message = 'Нууц үг хэтэрхий сул байна';
      }

      _showMessage(message);
    } catch (e) {
      // FirebaseAuthException биш бусад ерөнхий алдааг энд барьж байна.
      if (!mounted) return;

      _showMessage('Алдаа гарлаа: $e');
    } finally {
      // Register амжилттай болсон ч, алдаа гарсан ч loading state-ийг буцааж унтраана.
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

      // SafeArea нь status bar, notch-той давхцахаас хамгаална.
      body: SafeArea(
        // Keyboard гарч ирэх эсвэл жижиг дэлгэц дээр form багтахгүй үед scroll хийх боломжтой.
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Дээд талын welcome header хэсэг.
              SizedBox(
                height: 310,
                width: double.infinity,
                child: Stack(
                  children: [
                    // Header-ийн үндсэн gradient background.
                    Container(
                      height: 280,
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
                          bottomLeft: Radius.elliptical(220, 42),
                          bottomRight: Radius.elliptical(220, 42),
                        ),
                      ),
                    ),

                    // Зүүн дээд талын bubble decoration.
                    // Зөвхөн UI-г зөөлөн, өнгөлөг харагдуулах зорилготой.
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
                    // Onboarding screen рүү буцах боломж өгч байна.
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

                    // Header дээрх welcome title болон subtitle.
                    const Positioned.fill(
                      child: Padding(
                        padding: EdgeInsets.only(top: 86),
                        child: Column(
                          children: [
                            SizedBox(height: 34),
                            Text(
                              'Тавтай морилно уу?',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 28),
                            Text(
                              'Орлого, зарлагаа хянахад тань туслана',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Register form-ийн үндсэн хэсэг.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  children: [
                    // Хэрэглэгчийн бүтэн нэр оруулах талбар.
                    TextField(
                      controller: _nameController,
                      decoration: _inputDecoration('Бүтэн нэрээ оруулна уу?'),
                    ),

                    const SizedBox(height: 18),

                    // Email оруулах талбар.
                    // keyboardType email болгосон тул mobile keyboard дээр @ зэрэг тэмдэг ашиглахад амар.
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration('Имэйлээ оруулна уу?'),
                    ),

                    const SizedBox(height: 18),

                    // Password оруулах талбар.
                    // obscureText true тул password дэлгэц дээр нууж харагдана.
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: _inputDecoration('Нууц үгээ оруулaарай'),
                    ),

                    const SizedBox(height: 18),

                    // Password давтан оруулах талбар.
                    // _register() method дотор password-той адил эсэхийг шалгана.
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: true,
                      decoration: _inputDecoration(
                        'Нууц үгээ давтан оруулаарай',
                      ),
                    ),

                    const SizedBox(height: 34),

                    // Бүртгүүлэх button.
                    // Loading үед button идэвхгүй болж CircularProgressIndicator харуулна.
                    SizedBox(
                      width: double.infinity,
                      height: 72,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _register,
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
                          'Бүртгүүлэх',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 26),

                    // Хэрвээ хэрэглэгч account-тай бол Login screen рүү шилжих хэсэг.
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Хэрэглэгчийн эрхтэй юу?',
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 15,
                          ),
                        ),

                        // Нэвтрэх text дээр дарахад LoginScreen route-ийг дуудаж байна.
                        GestureDetector(
                          onTap: () {
                            Navigator.pushNamed(
                              context,
                              LoginScreen.routeName,
                            );
                          },
                          child: const Text(
                            'Нэвтрэх',
                            style: TextStyle(
                              color: Color(0xFF3E93BC),
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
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