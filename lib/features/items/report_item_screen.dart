import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_language.dart';
import 'campus_location_picker_screen.dart';

class ReportItemScreen extends StatefulWidget {
  final String itemType;

  const ReportItemScreen({
    super.key,
    required this.itemType,
  });

  @override
  State<ReportItemScreen> createState() => _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  static const String cloudName = 'zcnixzu0';
  static const String uploadPreset = 'backit_upload';

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  XFile? _selectedImage;
  String? _selectedCategory;
  CampusLocationResult? _selectedLocation;

  bool _isLoading = false;

  final List<String> _categories = [
    'Electronics',
    'Books',
    'Clothing',
    'Accessories',
    'Keys',
    'Bags',
    'Other',
  ];

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  String get normalizedItemType => widget.itemType.trim().toLowerCase();

  bool get isLost => normalizedItemType == 'lost';

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String categoryName(String category, bool isArabic) {
    const names = {
      'Electronics': 'إلكترونيات',
      'Books': 'كتب',
      'Clothing': 'ملابس',
      'Accessories': 'إكسسوارات',
      'Keys': 'مفاتيح',
      'Bags': 'حقائب',
      'Other': 'أخرى',
    };

    return isArabic ? names[category] ?? category : category;
  }

  Future<void> pickImage(
    ImageSource source,
    bool isArabic,
  ) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (image == null || !mounted) return;

      setState(() {
        _selectedImage = image;
      });
    } catch (e) {
      if (!mounted) return;

      showMessage(
        getText(
          isArabic,
          'تعذر اختيار الصورة.',
          'Could not select the image.',
        ),
      );
    }
  }

  void showImageOptions(bool isArabic) {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  getText(
                    isArabic,
                    'اختر مصدر الصورة',
                    'Choose Image Source',
                  ),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library,
                    color: orange,
                  ),
                  title: Text(
                    getText(isArabic, 'المعرض', 'Gallery'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    pickImage(ImageSource.gallery, isArabic);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt,
                    color: orange,
                  ),
                  title: Text(
                    getText(isArabic, 'الكاميرا', 'Camera'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    pickImage(ImageSource.camera, isArabic);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String> uploadImageToCloudinary() async {
    if (_selectedImage == null) return '';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = uploadPreset;

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        _selectedImage!.path,
      ),
    );

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 60),
    );

    final response = await http.Response.fromStream(streamedResponse);

    final Map<String, dynamic> responseData =
        jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      throw Exception(
        responseData['error']?['message'] ??
            'Cloudinary upload failed',
      );
    }

    final imageUrl = responseData['secure_url']?.toString();

    if (imageUrl == null || imageUrl.isEmpty) {
      throw Exception('Image URL was not returned');
    }

    return imageUrl;
  }

  Future<void> selectCampusLocation(bool isArabic) async {
    final result = await Navigator.push<CampusLocationResult>(
      context,
      MaterialPageRoute(
        builder: (context) => const CampusLocationPickerScreen(),
      ),
    );

    if (result == null || !mounted) return;

    setState(() {
      _selectedLocation = result;
    });
  }

  void showMessage(String message, {Color? color}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  Future<String> getReporterName(User user) async {
    try {
      final userDocument = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final userData = userDocument.data();

      final storedName = userData?['name']?.toString().trim();

      if (storedName != null && storedName.isNotEmpty) {
        return storedName;
      }

      return user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Student';
    } catch (_) {
      return user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Student';
    }
  }

  Future<void> submitReport(bool isArabic) async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      showMessage(
        getText(
          isArabic,
          'يرجى اختيار تصنيف الغرض.',
          'Please select an item category.',
        ),
      );
      return;
    }

    if (_selectedLocation == null) {
      showMessage(
        getText(
          isArabic,
          'يرجى تحديد موقع الغرض على الخريطة.',
          'Please select the item location on the map.',
        ),
      );
      return;
    }

    final initialUser = FirebaseAuth.instance.currentUser;

    if (initialUser == null) {
      showMessage(
        getText(
          isArabic,
          'يرجى تسجيل الدخول أولاً.',
          'Please sign in first.',
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await initialUser.reload();

      final user = FirebaseAuth.instance.currentUser;

      if (user == null || !user.emailVerified) {
        throw Exception('EMAIL_NOT_VERIFIED');
      }

      final reporterName = await getReporterName(user);

      if (!mounted) return;

      String imageUrl = '';

      if (_selectedImage != null) {
        imageUrl = await uploadImageToCloudinary();
      }

      if (!mounted) return;

      final itemData = <String, dynamic>{
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'type': normalizedItemType,
        'category': _selectedCategory,
        'location': _selectedLocation!.locationName,
        'latitude': _selectedLocation!.latitude,
        'longitude': _selectedLocation!.longitude,
        'userId': user.uid,
        'userName': reporterName,
        'imageUrl': imageUrl,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Debug: confirm the report type and data before sending to Firestore.
      debugPrint('REPORT TYPE: $normalizedItemType');
      debugPrint('REPORT DATA: $itemData');

      await FirebaseFirestore.instance
          .collection('items')
          .add(itemData);

      if (!mounted) return;

      showMessage(
        getText(
          isArabic,
          'تم إرسال البلاغ بنجاح!',
          'Report submitted successfully!',
        ),
        color: Colors.green.shade700,
      );

      Navigator.pop(context);
    } on FirebaseException catch (e) {
      debugPrint('FIREBASE ERROR CODE: ${e.code}');
      debugPrint('FIREBASE ERROR MESSAGE: ${e.message}');

      if (!mounted) return;

      showMessage(
        getText(
          isArabic,
          'تعذر حفظ البلاغ. رمز الخطأ: ${e.code}',
          'Could not save the report. Error: ${e.code}',
        ),
      );
    } catch (e) {
      if (!mounted) return;

      final isVerificationError =
          e.toString().contains('EMAIL_NOT_VERIFIED');

      showMessage(
        getText(
          isArabic,
          isVerificationError
              ? 'يرجى تفعيل بريدك الإلكتروني أولاً.'
              : 'تعذر رفع الصورة أو إرسال البلاغ. حاول مرة أخرى.',
          isVerificationError
              ? 'Please verify your email first.'
              : 'Could not upload the image or submit the report. Please try again.',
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

  Widget buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    required String? Function(String?) validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(icon, color: orange),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.07),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        errorStyle: const TextStyle(
          color: Colors.orangeAccent,
        ),
      ),
    );
  }

  Widget buildImageSection(bool isArabic) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          getText(
            isArabic,
            'صورة الغرض (اختياري)',
            'Item Image (Optional)',
          ),
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 12),
        if (_selectedImage != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.file(
              File(_selectedImage!.path),
              height: 190,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isLoading
                      ? null
                      : () => showImageOptions(isArabic),
                  icon: const Icon(Icons.edit),
                  label: Text(
                    getText(
                      isArabic,
                      'تغيير الصورة',
                      'Change Image',
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: orange,
                    side: const BorderSide(color: orange),
                  ),
                ),
              ),
              IconButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _selectedImage = null;
                        });
                      },
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ] else
          InkWell(
            onTap: _isLoading
                ? null
                : () => showImageOptions(isArabic),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.add_a_photo_outlined,
                    color: orange,
                    size: 42,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    getText(
                      isArabic,
                      'اضغط لإضافة صورة',
                      'Tap to Add an Image',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    getText(
                      isArabic,
                      'من المعرض أو الكاميرا',
                      'From Gallery or Camera',
                    ),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget buildLocationSection(bool isArabic) {
    final selected = _selectedLocation != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          getText(
            isArabic,
            'موقع الغرض داخل الجامعة',
            'Item Location on Campus',
          ),
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? orange : Colors.white24,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: orange,
                    size: 25,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      selected
                          ? _selectedLocation!.locationName
                          : getText(
                              isArabic,
                              'لم يتم تحديد الموقع بعد',
                              'No location selected yet',
                            ),
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : Colors.white54,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              if (selected) ...[
                const SizedBox(height: 8),
                Text(
                  '${_selectedLocation!.latitude.toStringAsFixed(6)}, '
                  '${_selectedLocation!.longitude.toStringAsFixed(6)}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading
                      ? null
                      : () => selectCampusLocation(isArabic),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(
                    getText(
                      isArabic,
                      selected
                          ? 'تغيير الموقع على الخريطة'
                          : 'تحديد الموقع على الخريطة',
                      selected
                          ? 'Change Map Location'
                          : 'Select Location on Map',
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
              isLost
                  ? getText(
                      isArabic,
                      'الإبلاغ عن غرض مفقود',
                      'Report a Lost Item',
                    )
                  : getText(
                      isArabic,
                      'الإبلاغ عن غرض تم العثور عليه',
                      'Report a Found Item',
                    ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Icon(
                        isLost
                            ? Icons.search
                            : Icons.volunteer_activism_outlined,
                        color: orange,
                        size: 65,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Center(
                      child: Text(
                        getText(
                          isArabic,
                          'أدخل تفاصيل الغرض لمساعدة الطلاب',
                          'Enter item details to help students',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    buildTextField(
                      label: getText(
                        isArabic,
                        'اسم الغرض',
                        'Item Name',
                      ),
                      hint: getText(
                        isArabic,
                        'مثال: هاتف، محفظة، كتاب...',
                        'Example: Phone, Wallet, Book...',
                      ),
                      controller: _titleController,
                      icon: Icons.inventory_2_outlined,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return getText(
                            isArabic,
                            'يرجى إدخال اسم الغرض',
                            'Please enter the item name',
                          );
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      getText(
                        isArabic,
                        'تصنيف الغرض',
                        'Item Category',
                      ),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      dropdownColor: cardColor,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.category_outlined,
                          color: orange,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.07),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      hint: Text(
                        getText(
                          isArabic,
                          'اختر التصنيف',
                          'Select Category',
                        ),
                        style: const TextStyle(color: Colors.white54),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(categoryName(category, isArabic)),
                        );
                      }).toList(),
                      onChanged: _isLoading
                          ? null
                          : (value) {
                              setState(() {
                                _selectedCategory = value;
                              });
                            },
                    ),
                    const SizedBox(height: 20),
                    buildTextField(
                      label: getText(
                        isArabic,
                        'وصف الغرض',
                        'Item Description',
                      ),
                      hint: getText(
                        isArabic,
                        'اكتب تفاصيل تساعد في التعرف على الغرض...',
                        'Write details that help identify the item...',
                      ),
                      controller: _descriptionController,
                      icon: Icons.description_outlined,
                      maxLines: 4,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return getText(
                            isArabic,
                            'يرجى كتابة وصف الغرض',
                            'Please describe the item',
                          );
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 22),
                    buildLocationSection(isArabic),
                    const SizedBox(height: 25),
                    buildImageSection(isArabic),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : () => submitReport(isArabic),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                getText(
                                  isArabic,
                                  'إرسال البلاغ',
                                  'Submit Report',
                                ),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}