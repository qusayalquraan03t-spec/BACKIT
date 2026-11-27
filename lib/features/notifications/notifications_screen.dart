
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_language.dart';
import '../items/claim_requests_screen.dart';
import '../reports/report_details_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  IconData getNotificationIcon(String type) {
    switch (type) {
      case 'new_claim':
        return Icons.person_add_alt_1_outlined;
      case 'claim_approved':
        return Icons.check_circle_outline;
      case 'claim_rejected':
        return Icons.cancel_outlined;
      case 'item_returned':
        return Icons.volunteer_activism_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  Color getNotificationColor(String type) {
    switch (type) {
      case 'new_claim':
        return orange;
      case 'claim_approved':
        return Colors.greenAccent;
      case 'claim_rejected':
        return Colors.redAccent;
      case 'item_returned':
        return Colors.lightBlueAccent;
      default:
        return blue;
    }
  }

  Future<void> markAsRead(
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    await reference.update({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAllAsRead(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> notifications,
  ) async {
    final batch = FirebaseFirestore.instance.batch();

    for (final notification in notifications) {
      final data = notification.data();

      if (data['isRead'] != true) {
        batch.update(notification.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }
    }

    await batch.commit();
  }

  Future<void> openNotification({
    required BuildContext context,
    required DocumentReference<Map<String, dynamic>> reference,
    required Map<String, dynamic> data,
    required bool isArabic,
  }) async {
    try {
      if (data['isRead'] != true) {
        await markAsRead(reference);
      }

      if (!context.mounted) return;

      final itemId = data['itemId']?.toString();

      if (itemId != null && itemId.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReportDetailsScreen(
              itemId: itemId,
            ),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getText(
              isArabic,
              'تعذر فتح الإشعار. حاول مرة أخرى.',
              'Could not open notification. Please try again.',
            ),
          ),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  String formatDate(dynamic value, bool isArabic) {
    if (value is! Timestamp) {
      return getText(isArabic, 'الآن', 'Just now');
    }

    final date = value.toDate();
    final now = DateTime.now();

    final difference = now.difference(date);

    if (difference.isNegative || difference.inMinutes < 1) {
      return getText(isArabic, 'الآن', 'Just now');
    }

    if (difference.inHours < 1) {
      return isArabic
          ? 'قبل ${difference.inMinutes} دقيقة'
          : '${difference.inMinutes} min ago';
    }

    if (difference.inDays < 1) {
      return isArabic
          ? 'قبل ${difference.inHours} ساعة'
          : '${difference.inHours} hr ago';
    }

    if (difference.inDays < 7) {
      return isArabic
          ? 'قبل ${difference.inDays} يوم'
          : '${difference.inDays} days ago';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  Widget notificationCard({
    required BuildContext context,
    required bool isArabic,
    required QueryDocumentSnapshot<Map<String, dynamic>> document,
  }) {
    final data = document.data();

    final type = data['type']?.toString() ?? '';
    final title = data['title']?.toString() ??
        getText(isArabic, 'إشعار جديد', 'New Notification');
    final message = data['message']?.toString() ?? '';
    final isRead = data['isRead'] == true;

    final color = getNotificationColor(type);

    return Card(
      color: isRead ? cardColor : blue.withValues(alpha: 0.35),
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isRead
              ? Colors.white.withValues(alpha: 0.05)
              : orange.withValues(alpha: 0.55),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openNotification(
          context: context,
          reference: document.reference,
          data: data,
          isArabic: isArabic,
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  getNotificationIcon(type),
                  color: color,
                  size: 25,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                              color: orange,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    if (message.isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          color: Colors.white38,
                          size: 13,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          formatDate(data['createdAt'], isArabic),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
                        ),
                        const Spacer(),
                        if (!isRead)
                          Text(
                            getText(
                              isArabic,
                              'غير مقروء',
                              'Unread',
                            ),
                            style: const TextStyle(
                              color: orange,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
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
    );
  }

  Widget notificationsTab(
    BuildContext context,
    bool isArabic,
    String uid,
  ) {
    final notificationsReference = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications');

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: notificationsReference
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: orange),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(25),
              child: Text(
                getText(
                  isArabic,
                  'تعذر تحميل الإشعارات. تحقق من اتصال الإنترنت وصلاحيات قاعدة البيانات.',
                  'Could not load notifications. Check your internet connection and database permissions.',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ),
          );
        }

        final notifications = snapshot.data?.docs ?? [];

        if (notifications.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.notifications_none,
                  color: orange,
                  size: 70,
                ),
                const SizedBox(height: 15),
                Text(
                  getText(
                    isArabic,
                    'لا توجد إشعارات حالياً.',
                    'No notifications yet.',
                  ),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          );
        }

        final unreadCount = notifications
            .where((document) => document.data()['isRead'] != true)
            .length;

        return Column(
          children: [
            if (unreadCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 12, 15, 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        getText(
                          isArabic,
                          'لديك $unreadCount إشعار غير مقروء',
                          '$unreadCount unread notifications',
                        ),
                        style: const TextStyle(
                          color: orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          await markAllAsRead(notifications);
                        } catch (e) {
                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                getText(
                                  isArabic,
                                  'تعذر تحديد الإشعارات كمقروءة.',
                                  'Could not mark notifications as read.',
                                ),
                              ),
                              backgroundColor: Colors.red.shade700,
                            ),
                          );
                        }
                      },
                      icon: const Icon(
                        Icons.done_all,
                        color: orange,
                        size: 18,
                      ),
                      label: Text(
                        getText(
                          isArabic,
                          'قراءة الكل',
                          'Mark all read',
                        ),
                        style: const TextStyle(
                          color: orange,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  return notificationCard(
                    context: context,
                    isArabic: isArabic,
                    document: notifications[index],
                  );
                },
              ),
            ),
          ],
        );
      },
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
                  'الإشعارات',
                  'Notifications',
                ),
              ),
            ),
            body: Center(
              child: Text(
                getText(
                  isArabic,
                  'يرجى تسجيل الدخول أولاً.',
                  'Please sign in first.',
                ),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: navy,
            appBar: AppBar(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              elevation: 0,
              title: Text(
                getText(
                  isArabic,
                  'الإشعارات',
                  'Notifications',
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              bottom: TabBar(
                indicatorColor: orange,
                labelColor: orange,
                unselectedLabelColor: Colors.white60,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.notifications_outlined),
                    text: getText(
                      isArabic,
                      'الإشعارات',
                      'Notifications',
                    ),
                  ),
                  Tab(
                    icon: const Icon(Icons.assignment_outlined),
                    text: getText(
                      isArabic,
                      'طلبات الاستلام',
                      'Claim Requests',
                    ),
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                notificationsTab(context, isArabic, user.uid),
                const ClaimRequestsScreen(),
              ],
            ),
          ),
        );
      },
    );
  }
}
