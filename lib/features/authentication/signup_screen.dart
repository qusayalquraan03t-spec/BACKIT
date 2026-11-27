
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_language.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _phoneConsent = false;

  final Color navy = const Color(0xFF0B1F3A);
  final Color blue = const Color(0xFF1556A8);
  final Color orange = const Color(0xFFF5A623);

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  bool isUniversityEmail(String email) {
    final parts = email.trim().toLowerCase().split('@');

    if (parts.length != 2 || parts[0].isEmpty) {
      return false;
    }

    final domain = parts[1];

    return domain == 'just.edu.jo' ||
        domain.endsWith('.just.edu.jo');
  }

  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'يرجى إدخال رقم الهاتف';
    }

    final phone = value.trim();

    if (!RegExp(r'^07[789][0-9]{7}$').hasMatch(phone)) {
      return 'أدخل رقم أردني صحيح مثل 0791234567';
    }

    return null;
  }

  Future<void> createAccount(bool isArabic) async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_phoneConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'يجب الموافقة على إظهار رقم الهاتف للطلاب.',
              'You must agree to make your phone number visible to students.',
            ),
          ),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final name = _nameController.text.trim();
      final email = _emailController.text.trim().toLowerCase();

      // Convert 07XXXXXXXX to +9627XXXXXXXX.
      final phone =
          '+962${_phoneController.text.trim().substring(1)}';

      // Create Firebase Authentication account.
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Account could not be created.');
      }

      await user.updateDisplayName(name);

      // Save pending profile information locally.
      // Firestore writes will happen after email verification.
      final preferences = await SharedPreferences.getInstance();

      await preferences.setString('pendingUserId', user.uid);
      await preferences.setString('pendingUserName', name);
      await preferences.setString('pendingUserEmail', email);
      await preferences.setString('pendingUserPhone', phone);
      await preferences.setBool('pendingPhonePublic', true);
      await preferences.setBool(
        'pendingPhoneVisibilityConsent',
        _phoneConsent,
      );

      // Send email verification.
      await user.sendEmailVerification();

      // Sign out until the email is verified.
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              getText(
                isArabic,
                'تحقق من بريدك الإلكتروني',
                'Verify your email',
              ),
            ),
            content: Text(
              getText(
                isArabic,
                'تم إنشاء حسابك بنجاح. أرسلنا رابط التحقق إلى بريدك الجامعي. افتح الرسالة واضغط على الرابط لتفعيل حسابك.\n\nإذا لم تجد الرسالة في صندوق الوارد، تأكد من مجلد الرسائل غير المرغوب فيها (Spam/Junk).',
                'Your account was created successfully. We sent a verification link to your university email. Open the email and click the link to verify your account.\n\nIf you cannot find the email in your inbox, check your Spam/Junk folder.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: Text(
                  getText(isArabic, 'حسناً', 'OK'),
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = getText(
            isArabic,
            'هذا البريد مسجل مسبقاً.',
            'This email is already registered.',
          );
          break;

        case 'invalid-email':
          message = getText(
            isArabic,
            'البريد الإلكتروني غير صحيح.',
            'Invalid email address.',
          );
          break;

        case 'weak-password':
          message = getText(
            isArabic,
            'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.',
            'Password is too weak. Use at least 6 characters.',
          );
          break;

        case 'network-request-failed':
          message = getText(
            isArabic,
            'تحقق من اتصال الإنترنت وحاول مرة أخرى.',
            'Check your internet connection and try again.',
          );
          break;

        default:
          message = e.message ??
              getText(
                isArabic,
                'حدث خطأ أثناء إنشاء الحساب.',
                'An error occurred while creating your account.',
              );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'حدث خطأ أثناء إنشاء الحساب. حاول مرة أخرى.',
              'An error occurred while creating your account. Please try again.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required String? Function(String?) validator,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: const TextStyle(color: Colors.white),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(icon, color: orange),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.07),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        errorStyle: const TextStyle(color: Colors.orangeAccent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isArabic,
      builder: (context, isArabic, child) {
        return Scaffold(
          backgroundColor: navy,
          appBar: AppBar(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(
              getText(isArabic, 'إنشاء حساب', 'Create Account'),
            ),
            actions: [
              TextButton(
                onPressed: AppLanguage.toggleLanguage,
                child: Text(
                  isArabic ? 'EN' : 'عربي',
                  style: TextStyle(
                    color: orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Container(
                        width: 105,
                        height: 105,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: orange,
                            width: 2,
                          ),
                          color: Colors.white,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/backit_logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Icon(
                                Icons.search,
                                color: blue,
                                size: 50,
                              );
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'BACKIT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        getText(
                          isArabic,
                          'أنشئ حسابك الجامعي وابدأ باستخدام التطبيق',
                          'Create your university account and get started',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 30),

                      buildField(
                        label: getText(
                          isArabic,
                          'الاسم الكامل',
                          'Full Name',
                        ),
                        hint: getText(
                          isArabic,
                          'أدخل اسمك الكامل',
                          'Enter your full name',
                        ),
                        controller: _nameController,
                        icon: Icons.person_outline,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return getText(
                              isArabic,
                              'يرجى إدخال الاسم الكامل',
                              'Please enter your full name',
                            );
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      buildField(
                        label: getText(
                          isArabic,
                          'رقم الهاتف',
                          'Phone Number',
                        ),
                        hint: '0791234567',
                        controller: _phoneController,
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: validatePhone,
                      ),

                      const SizedBox(height: 10),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: orange.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: orange.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.visibility_outlined,
                              color: orange,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                getText(
                                  isArabic,
                                  'تنبيه: رقم هاتفك سيكون ظاهراً لجميع مستخدمي BACKIT، ويمكنهم استخدامه للتواصل معك.',
                                  'Notice: Your phone number will be visible to all BACKIT users, who can use it to contact you.',
                                ),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      CheckboxListTile(
                        value: _phoneConsent,
                        onChanged: (value) {
                          setState(() {
                            _phoneConsent = value ?? false;
                          });
                        },
                        activeColor: orange,
                        checkColor: navy,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          getText(
                            isArabic,
                            'أوافق على إظهار رقم هاتفي لجميع مستخدمي التطبيق.',
                            'I agree to make my phone number visible to all app users.',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      buildField(
                        label: getText(
                          isArabic,
                          'البريد الجامعي',
                          'University Email',
                        ),
                        hint: 'example@cit.just.edu.jo',
                        controller: _emailController,
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return getText(
                              isArabic,
                              'يرجى إدخال البريد الإلكتروني',
                              'Please enter your email',
                            );
                          }

                          if (!isUniversityEmail(value)) {
                            return getText(
                              isArabic,
                              'يرجى استخدام بريد جامعي تابع لـ JUST',
                              'Please use a JUST university email',
                            );
                          }

                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      buildField(
                        label: getText(
                          isArabic,
                          'كلمة المرور',
                          'Password',
                        ),
                        hint: getText(
                          isArabic,
                          'أدخل كلمة المرور',
                          'Enter your password',
                        ),
                        controller: _passwordController,
                        icon: Icons.lock_outline,
                        obscureText: _hidePassword,
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _hidePassword = !_hidePassword;
                            });
                          },
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.white70,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 6) {
                            return getText(
                              isArabic,
                              'كلمة المرور يجب أن تكون 6 أحرف على الأقل',
                              'Password must be at least 6 characters',
                            );
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 18),

                      buildField(
                        label: getText(
                          isArabic,
                          'تأكيد كلمة المرور',
                          'Confirm Password',
                        ),
                        hint: getText(
                          isArabic,
                          'أعد إدخال كلمة المرور',
                          'Re-enter your password',
                        ),
                        controller: _confirmPasswordController,
                        icon: Icons.lock_outline,
                        obscureText: _hideConfirmPassword,
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _hideConfirmPassword =
                                  !_hideConfirmPassword;
                            });
                          },
                          icon: Icon(
                            _hideConfirmPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: Colors.white70,
                          ),
                        ),
                        validator: (value) {
                          if (value != _passwordController.text) {
                            return getText(
                              isArabic,
                              'كلمتا المرور غير متطابقتين',
                              'Passwords do not match',
                            );
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 28),

                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : () => createAccount(isArabic),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  getText(
                                    isArabic,
                                    'إنشاء الحساب',
                                    'Create Account',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text(
                          getText(
                            isArabic,
                            'لديك حساب بالفعل؟ تسجيل الدخول',
                            'Already have an account? Login',
                          ),
                          style: TextStyle(color: orange),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
