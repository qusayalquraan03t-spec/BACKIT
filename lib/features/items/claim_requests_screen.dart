
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_language.dart';

class ClaimRequestsScreen extends StatelessWidget {
  const ClaimRequestsScreen({super.key});

  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);
  static const Color cardColor = Color(0xFF142D4D);

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  void showMessage(
    BuildContext context,
    bool isArabic,
    String arabic,
    String english, {
    Color? color,
  }) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(getText(isArabic, arabic, english)),
        backgroundColor: color,
      ),
    );
  }

  Future<void> updateClaimStatus({
    required BuildContext context,
    required bool isArabic,
    required String itemId,
    required String claimId,
    required String status,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final db = FirebaseFirestore.instance;

      final itemRef = db.collection('items').doc(itemId);
      final claimRef = itemRef.collection('claims').doc(claimId);

      final notificationRef = db
          .collection('users')
          .doc(claimId)
          .collection('notifications')
          .doc();

      await db.runTransaction((transaction) async {
        final itemSnapshot = await transaction.get(itemRef);
        final claimSnapshot = await transaction.get(claimRef);

        if (!itemSnapshot.exists || !claimSnapshot.exists) {
          throw Exception('NOT_FOUND');
        }

        final itemData = itemSnapshot.data()!;
        final claimData = claimSnapshot.data()!;

        if (itemData['userId'] != user.uid) {
          throw Exception('NOT_OWNER');
        }

        if (claimData['status'] != 'pending') {
          throw Exception('ALREADY_DECIDED');
        }

        if (claimData['userId'] != claimId) {
          throw Exception('INVALID_CLAIM');
        }

        final itemTitle = itemData['title']?.toString() ?? 'Item';
        final isApproved = status == 'approved';

        final notificationTitle = isApproved
            ? getText(isArabic, 'تم قبول طلبك', 'Your request was approved')
            : getText(isArabic, 'تم رفض طلبك', 'Your request was rejected');

        final notificationMessage = isApproved
            ? getText(
                isArabic,
                'تمت الموافقة على طلب استلام "$itemTitle".',
                'Your claim request for "$itemTitle" was approved.',
              )
            : getText(
                isArabic,
                'تم رفض طلب استلام "$itemTitle".',
                'Your claim request for "$itemTitle" was rejected.',
              );

        transaction.update(claimRef, {
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
          'decisionAt': FieldValue.serverTimestamp(),
        });

        transaction.set(notificationRef, {
          'type': isApproved ? 'claim_approved' : 'claim_rejected',
          'title': notificationTitle,
          'message': notificationMessage,
          'itemId': itemId,
          'claimId': claimId,
          'itemTitle': itemTitle,
          'senderId': user.uid,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;

      showMessage(
        context,
        isArabic,
        status == 'approved'
            ? 'تم قبول الطلب وإرسال إشعار لصاحبه.'
            : 'تم رفض الطلب وإرسال إشعار لصاحبه.',
        status == 'approved'
            ? 'Request approved and notification sent.'
            : 'Request rejected and notification sent.',
        color: status == 'approved'
            ? Colors.green.shade700
            : Colors.red.shade700,
      );
    } catch (e) {
      String arabicMessage;
      String englishMessage;

      if (e.toString().contains('ALREADY_DECIDED')) {
        arabicMessage = 'تم اتخاذ قرار بهذا الطلب مسبقاً.';
        englishMessage = 'This request has already been decided.';
      } else if (e.toString().contains('NOT_OWNER')) {
        arabicMessage = 'ليس لديك صلاحية لتحديث هذا الطلب.';
        englishMessage = 'You are not allowed to update this request.';
      } else if (e.toString().contains('NOT_FOUND')) {
        arabicMessage = 'الطلب أو البلاغ غير موجود.';
        englishMessage = 'The request or report was not found.';
      } else if (e.toString().contains('INVALID_CLAIM')) {
        arabicMessage = 'بيانات الطلب غير صحيحة.';
        englishMessage = 'Invalid claim information.';
      } else {
        arabicMessage = 'تعذر تحديث الطلب. تحقق من الاتصال والصلاحيات.';
        englishMessage =
            'Could not update the request. Check connection and permissions.';
      }

      if (!context.mounted) return;

      showMessage(
        context,
        isArabic,
        arabicMessage,
        englishMessage,
        color: Colors.red.shade700,
      );
    }
  }

  Widget statusWidget(String status, bool isArabic) {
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

      default:
        label = getText(isArabic, 'قيد المراجعة', 'Pending');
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, color: color, size: 9),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget imagePlaceholder({
    double width = 95,
    double height = 95,
  }) {
    return Container(
      width: width,
      height: height,
      color: blue,
      child: const Icon(
        Icons.broken_image_outlined,
        color: Colors.white,
        size: 30,
      ),
    );
  }

  Widget evidenceImages(
    BuildContext context,
    List<dynamic> images,
    bool isArabic,
  ) {
    if (images.isEmpty) {
      return Text(
        getText(
          isArabic,
          'لم يتم إرفاق صور إثبات.',
          'No proof photos attached.',
        ),
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 12,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          getText(
            isArabic,
            'صور إثبات الملكية:',
            'Proof of ownership photos:',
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
            final imageUrl = value.toString();

            return GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (dialogContext) {
                    return Dialog(
                      backgroundColor: Colors.transparent,
                      child: InteractiveViewer(
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.broken_image,
                              color: Colors.white,
                              size: 70,
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  imageUrl,
                  width: 95,
                  height: 95,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;

                    return Container(
                      width: 95,
                      height: 95,
                      color: blue,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(
                        color: orange,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return imagePlaceholder();
                  },
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget emptyMessage(String message, IconData icon) {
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
            const SizedBox(height: 15),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget incomingTab(
    BuildContext context,
    bool isArabic,
    String uid,
  ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('items')
          .where('userId', isEqualTo: uid)
          .snapshots(),
      builder: (context, itemsSnapshot) {
        if (itemsSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: orange),
          );
        }

        if (itemsSnapshot.hasError) {
          return emptyMessage(
            getText(
              isArabic,
              'حدث خطأ أثناء تحميل بلاغاتك.',
              'Error loading your reports.',
            ),
            Icons.error_outline,
          );
        }

        final items = (itemsSnapshot.data?.docs ?? [])
            .where((doc) => doc.data()['type'] == 'found')
            .toList();

        if (items.isEmpty) {
          return emptyMessage(
            getText(
              isArabic,
              'لا توجد لديك بلاغات أغراض معثور عليها حتى الآن.',
              'You have no found-item reports yet.',
            ),
            Icons.inventory_2_outlined,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final itemDocument = items[index];
            final item = itemDocument.data();

            final itemTitle = item['title']?.toString() ??
                getText(isArabic, 'غرض بدون اسم', 'Unnamed Item');

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: itemDocument.reference
                  .collection('claims')
                  .snapshots(),
              builder: (context, claimsSnapshot) {
                if (claimsSnapshot.hasError) {
                  return const SizedBox.shrink();
                }

                if (claimsSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                      child: CircularProgressIndicator(color: orange),
                    ),
                  );
                }

                final claims =
                    (claimsSnapshot.data?.docs ?? []).toList();

                claims.sort((a, b) {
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

                if (claims.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 12,
                        bottom: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            color: orange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              itemTitle,
                              style: const TextStyle(
                                color: orange,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...claims.map((claimDocument) {
                      final claim = claimDocument.data();

                      final name =
                          claim['userName']?.toString() ?? 'Student';

                      final email =
                          claim['userEmail']?.toString() ?? '';

                      final message =
                          claim['message']?.toString() ?? '';

                      final status =
                          claim['status']?.toString() ?? 'pending';

                      final images = claim['evidenceImages'] is List
                          ? List<dynamic>.from(
                              claim['evidenceImages'] as List,
                            )
                          : <dynamic>[];

                      return Card(
                        color: cardColor,
                        margin: const EdgeInsets.only(bottom: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const CircleAvatar(
                                    backgroundColor: blue,
                                    child: Icon(
                                      Icons.person,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        if (email.isNotEmpty)
                                          Text(
                                            email,
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  statusWidget(status, isArabic),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                getText(
                                  isArabic,
                                  'تفاصيل الطلب:',
                                  'Request details:',
                                ),
                                style: const TextStyle(
                                  color: orange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                message,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 16),
                              evidenceImages(
                                context,
                                images,
                                isArabic,
                              ),
                              if (status == 'pending') ...[
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () =>
                                            updateClaimStatus(
                                          context: context,
                                          isArabic: isArabic,
                                          itemId: itemDocument.id,
                                          claimId: claimDocument.id,
                                          status: 'approved',
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: Text(
                                          getText(
                                            isArabic,
                                            'قبول',
                                            'Approve',
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () =>
                                            updateClaimStatus(
                                          context: context,
                                          isArabic: isArabic,
                                          itemId: itemDocument.id,
                                          claimId: claimDocument.id,
                                          status: 'rejected',
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.red,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: Text(
                                          getText(
                                            isArabic,
                                            'رفض',
                                            'Reject',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget sentTab(
    BuildContext context,
    bool isArabic,
    String uid,
  ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collectionGroup('claims')
          .where('userId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: orange),
          );
        }

        if (snapshot.hasError) {
          return emptyMessage(
            getText(
              isArabic,
              'حدث خطأ أثناء تحميل طلباتك.',
              'Error loading your requests.',
            ),
            Icons.error_outline,
          );
        }

        final claims = snapshot.data?.docs ?? [];

        if (claims.isEmpty) {
          return emptyMessage(
            getText(
              isArabic,
              'لم ترسل أي طلبات استلام حتى الآن.',
              'You have not submitted any claim requests yet.',
            ),
            Icons.inbox_outlined,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: claims.length,
          itemBuilder: (context, index) {
            final claimDocument = claims[index];
            final claim = claimDocument.data();

            final itemId = claimDocument.reference.parent.parent?.id ?? '';
            final itemTitle =
                claim['itemTitle']?.toString() ??
                    getText(isArabic, 'غرض بدون اسم', 'Unnamed Item');
            final message = claim['message']?.toString() ?? '';
            final status = claim['status']?.toString() ?? 'pending';

            return Card(
              color: cardColor,
              margin: const EdgeInsets.only(bottom: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          color: orange,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            itemTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        statusWidget(status, isArabic),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.5,
                      ),
                    ),
                    if (itemId.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            '/report-details',
                            arguments: itemId,
                          );
                        },
                        icon: const Icon(
                          Icons.open_in_new,
                          color: orange,
                        ),
                        label: Text(
                          getText(
                            isArabic,
                            'عرض البلاغ',
                            'View Report',
                          ),
                          style: const TextStyle(color: orange),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: navy,
        body: Center(
          child: Text(
            getText(
              AppLanguage.isArabic.value,
              'يرجى تسجيل الدخول أولاً.',
              'Please sign in first.',
            ),
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return ValueListenableBuilder<bool>(
      valueListenable: AppLanguage.isArabic,
      builder: (context, isArabic, child) {
        return DefaultTabController(
          length: 2,
          child: Scaffold(
            backgroundColor: navy,
            appBar: AppBar(
              backgroundColor: navy,
              foregroundColor: Colors.white,
              title: Text(
                getText(
                  isArabic,
                  'طلبات الاستلام',
                  'Claim Requests',
                ),
              ),
              bottom: TabBar(
                indicatorColor: orange,
                labelColor: orange,
                unselectedLabelColor: Colors.white70,
                tabs: [
                  Tab(
                    text: getText(
                      isArabic,
                      'الطلبات الواردة',
                      'Incoming',
                    ),
                  ),
                  Tab(
                    text: getText(
                      isArabic,
                      'طلباتي',
                      'My Requests',
                    ),
                  ),
                ],
              ),
            ),
            body: TabBarView(
              children: [
                incomingTab(context, isArabic, user.uid),
                sentTab(context, isArabic, user.uid),
              ],
            ),
          ),
        );
      },
    );
  }
}
