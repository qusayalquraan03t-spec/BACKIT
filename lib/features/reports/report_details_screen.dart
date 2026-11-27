
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_language.dart';

class ReportDetailsScreen extends StatefulWidget {
  final String itemId;

  const ReportDetailsScreen({
    super.key,
    required this.itemId,
  });

  @override
  State<ReportDetailsScreen> createState() =>
      _ReportDetailsScreenState();
}

class _ReportDetailsScreenState extends State<ReportDetailsScreen> {
  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  static const String cloudName = 'zcnixzu0';
  static const String uploadPreset = 'backit_upload';

  final TextEditingController _messageController =
      TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();

  List<XFile> _selectedImages = [];
  bool _isSubmitting = false;

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void showMessage(
    String message, {
    Color? color,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  Future<String> getCurrentUserName(User user) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      final name = data?['name']?.toString().trim() ?? '';

      if (name.isNotEmpty) {
        return name;
      }
    } catch (_) {
      // الرجوع إلى الاسم البديل عند تعذر قراءة الملف الشخصي.
    }

    final authName = user.displayName?.trim() ?? '';

    if (authName.isNotEmpty) {
      return authName;
    }

    return 'Student';
  }

  Future<String> uploadImage(XFile image) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = uploadPreset;
    request.fields['folder'] = 'backit/claims';

    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        image.path,
      ),
    );

    final response = await request.send().timeout(
      const Duration(seconds: 60),
    );

    final responseBody = await response.stream.bytesToString();

    if (response.statusCode != 200 &&
        response.statusCode != 201) {
      throw Exception('IMAGE_UPLOAD_FAILED');
    }

    final data =
        jsonDecode(responseBody) as Map<String, dynamic>;

    final url = data['secure_url']?.toString();

    if (url == null || url.isEmpty) {
      throw Exception('IMAGE_URL_MISSING');
    }

    return url;
  }

  Future<void> chooseEvidenceImages(
    bool isArabic,
    StateSetter setDialogState,
    List<XFile> images,
  ) async {
    try {
      final remaining = 3 - images.length;

      if (remaining <= 0) return;

      final selected = await _imagePicker.pickMultiImage(
        imageQuality: 80,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (selected.isEmpty) return;

      setDialogState(() {
        images.addAll(selected.take(remaining));
      });
    } catch (e) {
      showMessage(
        getText(
          isArabic,
          'تعذر اختيار الصور.',
          'Could not select images.',
        ),
      );
    }
  }

  Future<void> submitClaim({
    required BuildContext context,
    required bool isArabic,
    required String itemTitle,
    required String ownerId,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(
        getText(
          isArabic,
          'يرجى تسجيل الدخول أولاً.',
          'Please sign in first.',
        ),
      );
      return;
    }

    if (user.uid == ownerId) {
      showMessage(
        getText(
          isArabic,
          'لا يمكنك المطالبة ببلاغك الخاص.',
          'You cannot claim your own report.',
        ),
      );
      return;
    }

    try {
      await user.reload();
    } catch (_) {
      showMessage(
        getText(
          isArabic,
          'تعذر التحقق من حسابك. حاول مرة أخرى.',
          'Could not verify your account. Please try again.',
        ),
      );
      return;
    }

    final refreshedUser = FirebaseAuth.instance.currentUser;

    if (refreshedUser == null ||
        !refreshedUser.emailVerified) {
      showMessage(
        getText(
          isArabic,
          'يجب تفعيل بريدك الإلكتروني أولاً.',
          'Please verify your email first.',
        ),
      );
      return;
    }

    _messageController.clear();
    _selectedImages = [];
if (!context.mounted) return;
    final submission = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final images = <XFile>[];

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: cardColor,
              title: Text(
                getText(
                  isArabic,
                  'إثبات ملكية الغرض',
                  'Proof of Ownership',
                ),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      getText(
                        isArabic,
                        'اكتب تفاصيل تساعد صاحب البلاغ على التأكد أن الغرض يعود لك. ويمكنك إرفاق صور تثبت ملكيتك.',
                        'Describe details that help the owner verify the item belongs to you. You can also attach proof photos.',
                      ),
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _messageController,
                      maxLines: 4,
                      maxLength: 300,
                      style: const TextStyle(
                        color: Colors.white,
                      ),
                      decoration: InputDecoration(
                        hintText: getText(
                          isArabic,
                          'مثلاً: فقدت المحفظة اليوم وتحتوي على بطاقة جامعية...',
                          'For example: I lost this wallet today...',
                        ),
                        hintStyle: const TextStyle(
                          color: Colors.white54,
                        ),
                        filled: true,
                        fillColor: navy,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      getText(
                        isArabic,
                        'صور إثبات الملكية (حتى 3 صور)',
                        'Proof Photos (Up to 3)',
                      ),
                      style: const TextStyle(
                        color: orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...images.asMap().entries.map((entry) {
                          final index = entry.key;
                          final image = entry.value;

                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  File(image.path),
                                  width: 85,
                                  height: 85,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 2,
                                right: 2,
                                child: GestureDetector(
                                  onTap: () {
                                    setDialogState(() {
                                      images.removeAt(index);
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                        if (images.length < 3)
                          InkWell(
                            onTap: () => chooseEvidenceImages(
                              isArabic,
                              setDialogState,
                              images,
                            ),
                            child: Container(
                              width: 85,
                              height: 85,
                              decoration: BoxDecoration(
                                color: navy,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: orange,
                                ),
                              ),
                              child: const Icon(
                                Icons.add_a_photo_outlined,
                                color: orange,
                                size: 28,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      getText(
                        isArabic,
                        'إرفاق الصور اختياري، لكنه يساعد في إثبات الملكية.',
                        'Photos are optional but help prove ownership.',
                      ),
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: Text(
                    getText(isArabic, 'إلغاء', 'Cancel'),
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (_messageController.text.trim().isEmpty) {
                      return;
                    }

                    _selectedImages = List<XFile>.from(images);
                    Navigator.pop(dialogContext, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: navy,
                  ),
                  child: Text(
                    getText(
                      isArabic,
                      'إرسال الطلب',
                      'Send Request',
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (submission != true || !mounted) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      final db = FirebaseFirestore.instance;

      final itemRef = db.collection('items').doc(widget.itemId);

      // استخدام UID كمعرّف للطلب لمنع التكرار.
      final claimRef = itemRef
          .collection('claims')
          .doc(refreshedUser.uid);

      final notificationRef = db
          .collection('users')
          .doc(ownerId)
          .collection('notifications')
          .doc();

      // جلب اسم المستخدم الحقيقي من Firestore.
      final claimantName = await getCurrentUserName(refreshedUser);

      // التأكد من أن البلاغ ما زال متاحاً.
      final itemSnapshot = await itemRef.get();

      if (!itemSnapshot.exists) {
        throw Exception('ITEM_NOT_FOUND');
      }

      final itemData = itemSnapshot.data()!;

      if (itemData['userId'] != ownerId ||
          itemData['type'] != 'found' ||
          itemData['status'] != 'active') {
        throw Exception('ITEM_NOT_AVAILABLE');
      }

      final existingClaim = await claimRef.get();

      if (existingClaim.exists) {
        throw Exception('DUPLICATE_CLAIM');
      }

      // رفع صور إثبات الملكية إلى Cloudinary.
      final imageUrls = <String>[];

      for (final image in _selectedImages) {
        imageUrls.add(await uploadImage(image));
      }

      final message = _messageController.text.trim();

      // إنشاء الطلب والإشعار بعملية واحدة.
      await db.runTransaction((transaction) async {
        final latestItem = await transaction.get(itemRef);
        final latestClaim = await transaction.get(claimRef);

        if (!latestItem.exists) {
          throw Exception('ITEM_NOT_FOUND');
        }

        if (latestClaim.exists) {
          throw Exception('DUPLICATE_CLAIM');
        }

        final latestItemData = latestItem.data()!;

        if (latestItemData['userId'] != ownerId ||
            latestItemData['type'] != 'found' ||
            latestItemData['status'] != 'active') {
          throw Exception('ITEM_NOT_AVAILABLE');
        }

        transaction.set(claimRef, {
          'userId': refreshedUser.uid,
          'userName': claimantName,
          'userEmail': refreshedUser.email ?? '',
          'message': message,
          'itemTitle': itemTitle,
          'evidenceImages': imageUrls,
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.set(notificationRef, {
          'type': 'new_claim',
          'title': getText(
            isArabic,
            'طلب استلام جديد',
            'New Claim Request',
          ),
          'message': getText(
            isArabic,
            'يوجد طلب جديد لاستلام "$itemTitle".',
            'There is a new claim request for "$itemTitle".',
          ),
          'itemId': widget.itemId,
          'claimId': refreshedUser.uid,
          'itemTitle': itemTitle,
          'senderId': refreshedUser.uid,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      showMessage(
        getText(
          isArabic,
          'تم إرسال طلبك وصور الإثبات بنجاح!',
          'Your request and proof photos were sent successfully!',
        ),
        color: Colors.green.shade700,
      );
    } catch (e) {
      if (!mounted) return;

      String message;

      if (e.toString().contains('DUPLICATE_CLAIM')) {
        message = getText(
          isArabic,
          'لقد أرسلت طلباً لهذا الغرض من قبل.',
          'You have already submitted a request for this item.',
        );
      } else if (e.toString().contains('ITEM_NOT_AVAILABLE')) {
        message = getText(
          isArabic,
          'هذا الغرض لم يعد متاحاً لاستقبال الطلبات.',
          'This item is no longer available for claims.',
        );
      } else if (e.toString().contains('ITEM_NOT_FOUND')) {
        message = getText(
          isArabic,
          'البلاغ غير موجود.',
          'The report could not be found.',
        );
      } else if (e.toString().contains('IMAGE_UPLOAD_FAILED') ||
          e.toString().contains('IMAGE_URL_MISSING')) {
        message = getText(
          isArabic,
          'تعذر رفع إحدى الصور. حاول مرة أخرى.',
          'One of the images could not be uploaded. Please try again.',
        );
      } else {
  message = getText(
    isArabic,
    'تعذر إرسال الطلب. تحقق من الاتصال وصلاحيات قاعدة البيانات.',
    'Could not submit the request. Check your connection and database permissions.',
  );
}

      showMessage(message);
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget buildInfoRow(IconData icon, String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: orange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$label: $value',
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildMap(
    double latitude,
    double longitude,
    String locationName,
    bool isArabic,
  ) {
    final point = LatLng(latitude, longitude);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          getText(
            isArabic,
            'الموقع على الخريطة',
            'Location on Map',
          ),
          style: const TextStyle(
            color: orange,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: SizedBox(
            height: 220,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.backit.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 50,
                      height: 50,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 42,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          locationName,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget buildStatus(String status, bool isArabic) {
    late String label;
    late Color color;

    switch (status) {
      case 'approved':
        label = getText(isArabic, 'تمت الموافقة', 'Approved');
        color = Colors.greenAccent;
        break;
      case 'rejected':
        label = getText(isArabic, 'تم الرفض', 'Rejected');
        color = Colors.redAccent;
        break;
      case 'returned':
      case 'completed':
        label = getText(isArabic, 'تمت إعادة الغرض', 'Item Returned');
        color = Colors.lightBlueAccent;
        break;
      default:
        label = getText(isArabic, 'متاح', 'Active');
        color = orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget buildEvidenceImages(
    List<dynamic> images,
    bool isArabic,
  ) {
    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          getText(
            isArabic,
            'صور الغرض',
            'Item Images',
          ),
          style: const TextStyle(
            color: orange,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: images.map((value) {
            final url = value.toString();

            return GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (dialogContext) {
                    return Dialog(
                      backgroundColor: Colors.transparent,
                      child: InteractiveViewer(
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.broken_image,
                              color: Colors.white,
                              size: 60,
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  url,
                  width: 105,
                  height: 105,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 105,
                      height: 105,
                      color: blue,
                      child: const Icon(
                        Icons.broken_image,
                        color: Colors.white,
                      ),
                    );
                  },
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isArabic,
      builder: (context, isArabic, child) {
        final currentUser = FirebaseAuth.instance.currentUser;

        return Scaffold(
          backgroundColor: navy,
          appBar: AppBar(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(
              getText(
                isArabic,
                'تفاصيل البلاغ',
                'Report Details',
              ),
            ),
          ),
          body: StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('items')
                .doc(widget.itemId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: orange,
                  ),
                );
              }

              if (snapshot.hasError ||
                  !snapshot.hasData ||
                  !snapshot.data!.exists) {
                return Center(
                  child: Text(
                    getText(
                      isArabic,
                      'تعذر العثور على البلاغ.',
                      'Report not found.',
                    ),
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                );
              }

              final item = snapshot.data!.data()!;

              final title = item['title']?.toString() ?? '';
              final description =
                  item['description']?.toString() ?? '';
              final category = item['category']?.toString() ?? '';
              final location = item['location']?.toString() ?? '';
              final imageUrl = item['imageUrl']?.toString() ?? '';
              final ownerId = item['userId']?.toString() ?? '';
              final ownerName = item['userName']?.toString() ?? '';
              final type = item['type']?.toString() ?? 'lost';
              final status = item['status']?.toString() ?? 'active';

              final latitude = item['latitude'];
              final longitude = item['longitude'];

              final isFound = type == 'found';
              final isOwner = currentUser?.uid == ownerId;

              final hasCoordinates =
                  latitude is num && longitude is num;

              final evidenceImages = item['images'] is List
                  ? List<dynamic>.from(item['images'] as List)
                  : <dynamic>[];

              final canClaim = currentUser != null &&
                  currentUser.emailVerified &&
                  !isOwner &&
                  isFound &&
                  status == 'active';

              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            height: 230,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;

                              return _imagePlaceholder();
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return _imagePlaceholder();
                            },
                          )
                        : _imagePlaceholder(),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      buildStatus(status, isArabic),
                    ],
                  ),
                  const SizedBox(height: 15),
                  buildInfoRow(
                    Icons.category_outlined,
                    getText(isArabic, 'التصنيف', 'Category'),
                    category,
                  ),
                  buildInfoRow(
                    Icons.location_on_outlined,
                    getText(isArabic, 'الموقع', 'Location'),
                    location,
                  ),
                  buildInfoRow(
                    Icons.person_outline,
                    getText(isArabic, 'صاحب البلاغ', 'Reporter'),
                    ownerName,
                  ),
                  buildInfoRow(
                    Icons.label_outline,
                    getText(isArabic, 'نوع البلاغ', 'Report Type'),
                    isFound
                        ? getText(isArabic, 'تم العثور عليه', 'Found')
                        : getText(isArabic, 'مفقود', 'Lost'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    getText(isArabic, 'الوصف', 'Description'),
                    style: const TextStyle(
                      color: orange,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(
                      color: Colors.white70,
                      height: 1.6,
                      fontSize: 14,
                    ),
                  ),
                  buildEvidenceImages(evidenceImages, isArabic),
                  if (hasCoordinates)
                    buildMap(
                      latitude.toDouble(),
                      longitude.toDouble(),
                      location,
                      isArabic,
                    ),
                  const SizedBox(height: 25),
                  if (canClaim)
                    SizedBox(
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : () => submitClaim(
                                  context: context,
                                  isArabic: isArabic,
                                  itemTitle: title,
                                  ownerId: ownerId,
                                ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: navy,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: navy,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.front_hand),
                        label: Text(
                          getText(
                            isArabic,
                            'هذا غرضي - تقديم طلب استلام',
                            'This Is Mine - Submit Claim',
                          ),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  if (currentUser != null &&
                      !currentUser.emailVerified &&
                      !isOwner &&
                      isFound &&
                      status == 'active')
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        getText(
                          isArabic,
                          'يرجى تفعيل بريدك الإلكتروني لتقديم طلب استلام.',
                          'Please verify your email to submit a claim.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  if (isOwner)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: blue.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        getText(
                          isArabic,
                          'هذا البلاغ خاص بك.',
                          'This is your report.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  if (!isOwner && !isFound)
                    Text(
                      getText(
                        isArabic,
                        'طلبات الاستلام متاحة للبلاغات التي تم العثور عليها فقط.',
                        'Claim requests are available for found items only.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white54,
                      ),
                    ),
                  if (status != 'active' && !isOwner)
                    Text(
                      getText(
                        isArabic,
                        'هذا البلاغ لم يعد متاحاً لاستقبال الطلبات.',
                        'This report is no longer accepting requests.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white54,
                      ),
                    ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 200,
      width: double.infinity,
      color: cardColor,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: orange,
        size: 65,
      ),
    );
  }
}
