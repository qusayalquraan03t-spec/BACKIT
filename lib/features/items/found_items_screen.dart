
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_language.dart';
import '../reports/report_details_screen.dart';

class FoundItemsScreen extends StatelessWidget {
  const FoundItemsScreen({super.key});

  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  Widget messageWidget(String message, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: orange,
              size: 65,
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
          ],
        ),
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
            appBar: AppBar(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              title: Text(
                getText(
                  isArabic,
                  'الأغراض التي تم العثور عليها',
                  'Found Items',
                ),
              ),
            ),
            body: messageWidget(
              getText(
                isArabic,
                'يرجى تسجيل الدخول أولاً.',
                'Please sign in first.',
              ),
              Icons.lock_outline,
            ),
          );
        }

        if (!user.emailVerified) {
          return Scaffold(
            backgroundColor: navy,
            appBar: AppBar(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              title: Text(
                getText(
                  isArabic,
                  'الأغراض التي تم العثور عليها',
                  'Found Items',
                ),
              ),
            ),
            body: messageWidget(
              getText(
                isArabic,
                'يرجى تفعيل بريدك الإلكتروني أولاً.',
                'Please verify your email first.',
              ),
              Icons.mark_email_unread_outlined,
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
              getText(
                isArabic,
                'الأغراض التي تم العثور عليها',
                'Found Items',
              ),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('items')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: orange,
                  ),
                );
              }

              if (snapshot.hasError) {
                return messageWidget(
                  getText(
                    isArabic,
                    'حدث خطأ أثناء تحميل الأغراض. حاول مرة أخرى.',
                    'An error occurred while loading items. Please try again.',
                  ),
                  Icons.error_outline,
                );
              }

              final items = snapshot.data?.docs.where((doc) {
                    final data = doc.data();

                    final type = data['type']?.toString() ?? '';
                    final status = data['status']?.toString() ?? 'active';

                    return type == 'found' && status == 'active';
                  }).toList() ??
                  [];

              // ترتيب الأغراض من الأحدث إلى الأقدم.
              items.sort((a, b) {
                final dateA = a.data()['createdAt'];
                final dateB = b.data()['createdAt'];

                final timeA = dateA is Timestamp
                    ? dateA.millisecondsSinceEpoch
                    : 0;

                final timeB = dateB is Timestamp
                    ? dateB.millisecondsSinceEpoch
                    : 0;

                return timeB.compareTo(timeA);
              });

              if (items.isEmpty) {
                return messageWidget(
                  getText(
                    isArabic,
                    'لا توجد أغراض تم العثور عليها حالياً.',
                    'No found items available right now.',
                  ),
                  Icons.inventory_2_outlined,
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final doc = items[index];
                  final data = doc.data();

                  final title = data['title']?.toString() ?? '';
                  final description =
                      data['description']?.toString() ?? '';
                  final category = data['category']?.toString() ?? '';
                  final location = data['location']?.toString() ?? '';
                  final imageUrl = data['imageUrl']?.toString() ?? '';

                  return _FoundItemCard(
                    title: title,
                    description: description,
                    category: category,
                    location: location,
                    imageUrl: imageUrl,
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReportDetailsScreen(
                            itemId: doc.id,
                          ),
                        ),
                      );
                    },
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

class _FoundItemCard extends StatelessWidget {
  final String title;
  final String description;
  final String category;
  final String location;
  final String imageUrl;
  final bool isArabic;
  final VoidCallback onTap;

  const _FoundItemCard({
    required this.title,
    required this.description,
    required this.category,
    required this.location,
    required this.imageUrl,
    required this.isArabic,
    required this.onTap,
  });

  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  String getText(String arabic, String english) {
    return isArabic ? arabic : english;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: cardColor,
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                height: 190,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return Container(
                    height: 190,
                    width: double.infinity,
                    color: blue,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: orange,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return _placeholder();
                },
              )
            else
              _placeholder(),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: orange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          getText('تم العثور عليه', 'Found'),
                          style: const TextStyle(
                            color: orange,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (description.isNotEmpty)
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (category.isNotEmpty)
                    _infoRow(
                      Icons.category_outlined,
                      category,
                    ),
                  if (location.isNotEmpty)
                    _infoRow(
                      Icons.location_on_outlined,
                      location,
                    ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        getText('عرض التفاصيل', 'View Details'),
                        style: const TextStyle(
                          color: orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        isArabic
                            ? Icons.arrow_back
                            : Icons.arrow_forward,
                        color: orange,
                        size: 18,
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

  Widget _infoRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            icon,
            color: orange,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      height: 190,
      width: double.infinity,
      color: blue,
      child: const Icon(
        Icons.inventory_2_outlined,
        color: orange,
        size: 65,
      ),
    );
  }
}
