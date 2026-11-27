
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_language.dart';
import '../home/home_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _hidePassword = true;

  final Color navy = const Color(0xFF0B1F3A);
  final Color blue = const Color(0xFF1556A8);
  final Color orange = const Color(0xFFF5A623);

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // SAVE PENDING USER PROFILE AFTER EMAIL VERIFICATION
  Future<void> completeUserProfile(User user) async {
    final preferences = await SharedPreferences.getInstance();

    final pendingUserId = preferences.getString('pendingUserId');

    // No pending registration data: this is an existing account.
    if (pendingUserId != user.uid) {
      return;
    }

    final name = preferences.getString('pendingUserName');
    final email = preferences.getString('pendingUserEmail');
    final phone = preferences.getString('pendingUserPhone');

    final phonePublic =
        preferences.getBool('pendingPhonePublic') ?? false;

    final phoneConsent =
        preferences.getBool('pendingPhoneVisibilityConsent') ?? false;

    if (name == null || email == null || phone == null) {
      throw Exception(
        'Pending registration information is incomplete.',
      );
    }

    if (!phoneConsent) {
      throw Exception('Phone visibility consent is missing.');
    }

    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    final publicUserReference =
        firestore.collection('users').doc(user.uid);

    final privateUserReference =
        firestore.collection('privateUsers').doc(user.uid);

    batch.set(publicUserReference, {
      'uid': user.uid,
      'name': name,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
      'phonePublic': phonePublic,
      'phoneVisibilityConsent': phoneConsent,
    });

    batch.set(privateUserReference, {
      'phone': phone,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    // Clear temporary registration data only after successful saving.
    await preferences.remove('pendingUserId');
    await preferences.remove('pendingUserName');
    await preferences.remove('pendingUserEmail');
    await preferences.remove('pendingUserPhone');
    await preferences.remove('pendingPhonePublic');
    await preferences.remove('pendingPhoneVisibilityConsent');
  }

  // LOGIN
  Future<void> login(bool isArabic) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final credential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = credential.user;

      if (user == null) {
        throw FirebaseAuthException(code: 'user-not-found');
      }

      await user.reload();

      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        throw FirebaseAuthException(code: 'user-not-found');
      }

      if (!currentUser.emailVerified) {
        if (!mounted) return;

        final verified = await showVerificationDialog(
          currentUser,
          isArabic,
        );

        if (verified && mounted) {
          await finishVerifiedLogin(isArabic);
        }

        return;
      }

      await finishVerifiedLogin(isArabic);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'user-not-found':
          message = getText(
            isArabic,
            'لا يوجد حساب بهذا البريد الإلكتروني.',
            'No account found with this email.',
          );
          break;

        case 'wrong-password':
        case 'invalid-credential':
          message = getText(
            isArabic,
            'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
            'Incorrect email or password.',
          );
          break;

        case 'invalid-email':
          message = getText(
            isArabic,
            'البريد الإلكتروني غير صحيح.',
            'Invalid email address.',
          );
          break;

        case 'user-disabled':
          message = getText(
            isArabic,
            'تم تعطيل هذا الحساب.',
            'This account has been disabled.',
          );
          break;

        case 'too-many-requests':
          message = getText(
            isArabic,
            'محاولات كثيرة. حاول مرة أخرى لاحقاً.',
            'Too many attempts. Try again later.',
          );
          break;

        case 'network-request-failed':
          message = getText(
            isArabic,
            'تحقق من اتصال الإنترنت.',
            'Check your internet connection.',
          );
          break;

        default:
          message = e.message ??
              getText(
                isArabic,
                'حدث خطأ أثناء تسجيل الدخول.',
                'An error occurred while logging in.',
              );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'تعذر حفظ بيانات الحساب. رمز الخطأ: ${e.code}',
              'Could not save account information. Error: ${e.code}',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'حدث خطأ أثناء تجهيز الحساب. حاول مرة أخرى.',
              'An error occurred while setting up your account. Please try again.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // COMPLETE VERIFIED LOGIN
  Future<void> finishVerifiedLogin(bool isArabic) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw FirebaseAuthException(code: 'user-not-found');
      }

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (refreshedUser == null || !refreshedUser.emailVerified) {
        throw FirebaseAuthException(
          code: 'email-not-verified',
          message: 'Email is not verified.',
        );
      }

      await completeUserProfile(refreshedUser);

      if (!mounted) return;

      navigateToHome();
    } on FirebaseException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'تعذر حفظ بيانات الحساب. رمز الخطأ: ${e.code}',
              'Could not save account information. Error: ${e.code}',
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'تعذر إكمال إعداد الحساب. حاول تسجيل الدخول مرة أخرى.',
              'Could not complete account setup. Please log in again.',
            ),
          ),
        ),
      );
    }
  }

  // EMAIL VERIFICATION DIALOG
  Future<bool> showVerificationDialog(
    User user,
    bool isArabic,
  ) async {
    bool isSending = false;
    bool isChecking = false;
    String statusMessage = '';

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF142D4D),
              title: Text(
                getText(
                  isArabic,
                  'تحقق من بريدك الجامعي',
                  'Verify your university email',
                ),
                style: const TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.mark_email_unread_outlined,
                    color: Color(0xFFF5A623),
                    size: 55,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    getText(
                      isArabic,
                      'حسابك موجود، لكن بريدك الإلكتروني لم يتم التحقق منه بعد. افتح رسالة التحقق واضغط على الرابط.',
                      'Your account exists, but your email has not been verified yet. Open the verification email and click the link.',
                    ),
                    style: const TextStyle(
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),
                  if (statusMessage.isNotEmpty) ...[
                    const SizedBox(height: 15),
                    Text(
                      statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFF5A623),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSending || isChecking
                      ? null
                      : () async {
                          setDialogState(() {
                            isSending = true;
                            statusMessage = '';
                          });

                          try {
                            await user.sendEmailVerification();

                            setDialogState(() {
                              statusMessage = getText(
                                isArabic,
                                'تم طلب إرسال رابط جديد. افحص بريدك ومجلد Spam.',
                                'A new verification email was requested. Check your inbox and spam folder.',
                              );
                            });
                          } on FirebaseAuthException catch (e) {
                            setDialogState(() {
                              statusMessage =
                                  e.code == 'too-many-requests'
                                      ? getText(
                                          isArabic,
                                          'طلبات كثيرة. انتظر قليلاً ثم حاول.',
                                          'Too many requests. Wait a little and try again.',
                                        )
                                      : getText(
                                          isArabic,
                                          'تعذر إرسال الرسالة. حاول مرة أخرى.',
                                          'Could not send the email. Please try again.',
                                        );
                            });
                          } finally {
                            setDialogState(() {
                              isSending = false;
                            });
                          }
                        },
                  child: isSending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          getText(
                            isArabic,
                            'إعادة إرسال الرابط',
                            'Resend verification',
                          ),
                          style: const TextStyle(
                            color: Color(0xFFF5A623),
                          ),
                        ),
                ),
                TextButton(
                  onPressed: isSending || isChecking
                      ? null
                      : () async {
                          setDialogState(() {
                            isChecking = true;
                            statusMessage = '';
                          });

                          try {
                            await user.reload();

                            final refreshedUser =
                                FirebaseAuth.instance.currentUser;

                            if (refreshedUser != null &&
                                refreshedUser.emailVerified) {
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext, true);
                              }
                              return;
                            }

                            setDialogState(() {
                              statusMessage = getText(
                                isArabic,
                                'لم يتم التحقق بعد. افتح رابط الرسالة ثم حاول مجدداً.',
                                'Email is not verified yet. Open the email link and try again.',
                              );
                            });
                          } catch (e) {
                            setDialogState(() {
                              statusMessage = getText(
                                isArabic,
                                'تعذر فحص حالة البريد. تحقق من الإنترنت.',
                                'Could not check email status. Check your internet connection.',
                              );
                            });
                          } finally {
                            if (dialogContext.mounted) {
                              setDialogState(() {
                                isChecking = false;
                              });
                            }
                          }
                        },
                  child: isChecking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          getText(
                            isArabic,
                            'تحققت من بريدي',
                            'I verified my email',
                          ),
                          style: const TextStyle(color: Colors.white),
                        ),
                ),
                TextButton(
                  onPressed: isSending || isChecking
                      ? null
                      : () {
                          Navigator.pop(dialogContext, false);
                        },
                  child: Text(
                    getText(isArabic, 'لاحقاً', 'Later'),
                    style: const TextStyle(color: Colors.white54),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    return result ?? false;
  }

  // NAVIGATE TO HOME
  void navigateToHome() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => const HomeScreen(),
      ),
      (route) => false,
    );
  }

  // RESET PASSWORD
  Future<void> resetPassword(bool isArabic) async {
    final email = _emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'أدخل بريدك الإلكتروني أولاً.',
              'Enter your email address first.',
            ),
          ),
        ),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'تم إرسال رابط إعادة تعيين كلمة المرور.',
              'Password reset link sent to your email.',
            ),
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ??
                getText(
                  isArabic,
                  'تعذر إرسال رابط إعادة التعيين.',
                  'Could not send the reset link.',
                ),
          ),
        ),
      );
    }
  }

  // TEXT FIELD
  Widget buildField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required String? Function(String?) validator,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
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
              getText(isArabic, 'تسجيل الدخول', 'Login'),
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
                        width: 120,
                        height: 120,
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
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      const Text(
                        'BACKIT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 3,
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        getText(
                          isArabic,
                          'مرحباً بعودتك! سجّل دخولك للمتابعة',
                          'Welcome back! Login to continue',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),

                      const SizedBox(height: 35),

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
                          if (value == null ||
                              value.trim().isEmpty ||
                              !value.contains('@')) {
                            return getText(
                              isArabic,
                              'أدخل بريداً إلكترونياً صحيحاً',
                              'Enter a valid email address',
                            );
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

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
                          if (value == null || value.isEmpty) {
                            return getText(
                              isArabic,
                              'يرجى إدخال كلمة المرور',
                              'Please enter your password',
                            );
                          }
                          return null;
                        },
                      ),

                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          onPressed: () => resetPassword(isArabic),
                          child: Text(
                            getText(
                              isArabic,
                              'نسيت كلمة المرور؟',
                              'Forgot password?',
                            ),
                            style: TextStyle(color: orange),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isLoading
                              ? null
                              : () => login(isArabic),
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
                                    'تسجيل الدخول',
                                    'Login',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),

                      const SizedBox(height: 25),

                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const SignupScreen(),
                            ),
                          );
                        },
                        child: Text(
                          getText(
                            isArabic,
                            'ليس لديك حساب؟ أنشئ حساباً جديداً',
                            "Don't have an account? Sign up",
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: orange,
                            fontSize: 14,
                          ),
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
