
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_language.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  bool _isEditing = false;
  bool _isSaving = false;
  bool _phonePublic = false;

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  String? validatePhone(String? value, bool isArabic) {
    final phone = value?.trim() ?? '';

    if (phone.isEmpty) {
      return getText(
        isArabic,
        'يرجى إدخال رقم الهاتف.',
        'Please enter your phone number.',
      );
    }

    if (!RegExp(r'^07[789][0-9]{7}$').hasMatch(phone)) {
      return getText(
        isArabic,
        'أدخل رقم هاتف أردني صحيح مثل 0791234567.',
        'Enter a valid Jordanian number, e.g. 0791234567.',
      );
    }

    return null;
  }

  String toLocalPhone(String phone) {
    if (phone.startsWith('+962')) {
      return '0${phone.substring(4)}';
    }

    return phone;
  }

  String toInternationalPhone(String phone) {
    if (phone.startsWith('0')) {
      return '+962${phone.substring(1)}';
    }

    return phone;
  }

  void showMessage(
    bool isArabic,
    String arabic,
    String english, {
    Color? color,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(getText(isArabic, arabic, english)),
        backgroundColor: color,
      ),
    );
  }

  void loadControllers(
    Map<String, dynamic> userData,
    Map<String, dynamic> privateData,
  ) {
    if (_isEditing) return;

    _nameController.text =
        userData['name']?.toString() ??
        FirebaseAuth.instance.currentUser?.displayName ??
        '';

    _emailController.text =
        userData['email']?.toString() ??
        FirebaseAuth.instance.currentUser?.email ??
        '';

    _phoneController.text =
        toLocalPhone(privateData['phone']?.toString() ?? '');

    _phonePublic =
        userData['phonePublic'] == true &&
        userData['phoneVisibilityConsent'] == true;
  }

  Future<void> saveProfile(bool isArabic) async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final name = _nameController.text.trim();
      final phone = toInternationalPhone(
        _phoneController.text.trim(),
      );

      final db = FirebaseFirestore.instance;

      final userRef = db.collection('users').doc(user.uid);
      final privateRef =
          db.collection('privateUsers').doc(user.uid);

      final batch = db.batch();

      batch.update(userRef, {
        'name': name,
        'phonePublic': _phonePublic,
        'phoneVisibilityConsent': _phonePublic,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        privateRef,
        {
          'phone': phone,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      await user.updateDisplayName(name);

      if (!mounted) return;

      setState(() {
        _isEditing = false;
      });

      showMessage(
        isArabic,
        'تم تحديث بياناتك بنجاح.',
        'Your profile was updated successfully.',
        color: Colors.green.shade700,
      );
    } on FirebaseException catch (e) {
      showMessage(
        isArabic,
        'تعذر تحديث البيانات. رمز الخطأ: ${e.code}',
        'Could not update profile. Error: ${e.code}',
        color: Colors.red.shade700,
      );
    } catch (e) {
      showMessage(
        isArabic,
        'حدث خطأ أثناء حفظ البيانات.',
        'An error occurred while saving your profile.',
        color: Colors.red.shade700,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool enabled,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(icon, color: orange),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
      ),
    );
  }

  Widget infoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: orange, size: 23),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value.isEmpty ? '-' : value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isArabic,
      builder: (context, isArabic, child) {
        final user = FirebaseAuth.instance.currentUser;

        if (user == null) {
          return Scaffold(
            backgroundColor: navy,
            body: Center(
              child: Text(
                getText(
                  isArabic,
                  'يرجى تسجيل الدخول أولاً.',
                  'Please sign in first.',
                ),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: navy,
          appBar: AppBar(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(
              getText(isArabic, 'الملف الشخصي', 'My Profile'),
            ),
            actions: [
              TextButton(
                onPressed: AppLanguage.toggleLanguage,
                child: Text(
                  isArabic ? 'EN' : 'عربي',
                  style: const TextStyle(
                    color: orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: orange),
                );
              }

              if (userSnapshot.hasError ||
                  !userSnapshot.hasData ||
                  !userSnapshot.data!.exists) {
                return Center(
                  child: Text(
                    getText(
                      isArabic,
                      'تعذر تحميل بيانات الحساب.',
                      'Could not load account information.',
                    ),
                    style: const TextStyle(color: Colors.white70),
                  ),
                );
              }

              final userData = userSnapshot.data!.data()!;

              return StreamBuilder<
                  DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('privateUsers')
                    .doc(user.uid)
                    .snapshots(),
                builder: (context, privateSnapshot) {
                  if (privateSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(color: orange),
                    );
                  }

                  if (privateSnapshot.hasError) {
                    return Center(
                      child: Text(
                        getText(
                          isArabic,
                          'تعذر تحميل رقم الهاتف.',
                          'Could not load phone number.',
                        ),
                        style: const TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  final privateData =
                      privateSnapshot.data?.data() ?? {};

                  if (!_isEditing) {
                    loadControllers(userData, privateData);
                  }

                  final name =
                      userData['name']?.toString() ??
                      user.displayName ??
                      '';

                  final email =
                      userData['email']?.toString() ??
                      user.email ??
                      '';

                  final phone =
                      privateData['phone']?.toString() ?? '';

                  final isPhonePublic =
                      userData['phonePublic'] == true &&
                      userData['phoneVisibilityConsent'] == true;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          Center(
                            child: Container(
                              width: 115,
                              height: 115,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: blue,
                                border: Border.all(
                                  color: orange,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 65,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: Text(
                              name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              getText(
                                isArabic,
                                'حساب طالب في جامعة العلوم والتكنولوجيا',
                                'JUST Student Account',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 30),
                          Text(
                            getText(
                              isArabic,
                              'معلومات الحساب',
                              'Account Information',
                            ),
                            style: const TextStyle(
                              color: orange,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          buildField(
                            label: getText(
                              isArabic,
                              'الاسم الكامل',
                              'Full Name',
                            ),
                            controller: _nameController,
                            icon: Icons.person_outline,
                            enabled: _isEditing,
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return getText(
                                  isArabic,
                                  'أدخل الاسم الكامل.',
                                  'Enter your full name.',
                                );
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          buildField(
                            label: getText(
                              isArabic,
                              'البريد الجامعي',
                              'University Email',
                            ),
                            controller: _emailController,
                            icon: Icons.email_outlined,
                            enabled: false,
                          ),
                          const SizedBox(height: 14),
                          buildField(
                            label: getText(
                              isArabic,
                              'رقم الهاتف',
                              'Phone Number',
                            ),
                            controller: _phoneController,
                            icon: Icons.phone_outlined,
                            enabled: _isEditing,
                            hint: '0791234567',
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            validator: (value) =>
                                validatePhone(value, isArabic),
                          ),
                          const SizedBox(height: 15),
                          if (_isEditing)
                            SwitchListTile(
                              value: _phonePublic,
                              onChanged: (value) {
                                setState(() {
                                  _phonePublic = value;
                                });
                              },
                              activeThumbColor: orange,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                getText(
                                  isArabic,
                                  'إظهار رقم الهاتف للطلاب',
                                  'Show phone number to students',
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                              subtitle: Text(
                                getText(
                                  isArabic,
                                  'عند إيقاف الخيار لن يظهر رقمك في الملف العام.',
                                  'When disabled, your number will not appear publicly.',
                                ),
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          else
                            infoCard(
                              icon: Icons.visibility_outlined,
                              title: getText(
                                isArabic,
                                'إظهار رقم الهاتف',
                                'Phone visibility',
                              ),
                              value: getText(
                                isArabic,
                                isPhonePublic
                                    ? 'ظاهر للطلاب'
                                    : 'مخفي',
                                isPhonePublic
                                    ? 'Visible to students'
                                    : 'Hidden',
                              ),
                            ),
                          if (!_isEditing && phone.isNotEmpty)
                            infoCard(
                              icon: Icons.phone,
                              title: getText(
                                isArabic,
                                'رقم الهاتف',
                                'Phone Number',
                              ),
                              value: toLocalPhone(phone),
                            ),
                          const SizedBox(height: 24),
                          if (!_isEditing)
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _isEditing = true;
                                  });
                                },
                                icon: const Icon(Icons.edit),
                                label: Text(
                                  getText(
                                    isArabic,
                                    'تعديل البيانات',
                                    'Edit Profile',
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: blue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                ),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _isSaving
                                        ? null
                                        : () => saveProfile(isArabic),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: orange,
                                      foregroundColor: navy,
                                      minimumSize:
                                          const Size.fromHeight(50),
                                    ),
                                    child: _isSaving
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              color: navy,
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            getText(
                                              isArabic,
                                              'حفظ التعديلات',
                                              'Save Changes',
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _isSaving
                                        ? null
                                        : () {
                                            setState(() {
                                              _isEditing = false;
                                              _nameController.text = name;
                                              _emailController.text = email;
                                              _phoneController.text =
                                                  toLocalPhone(phone);
                                              _phonePublic = isPhonePublic;
                                            });
                                          },
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size.fromHeight(50),
                                      side: const BorderSide(
                                        color: Colors.white54,
                                      ),
                                    ),
                                    child: Text(
                                      getText(
                                        isArabic,
                                        'إلغاء',
                                        'Cancel',
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
