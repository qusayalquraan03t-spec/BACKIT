
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/constants/app_language.dart';
import '../authentication/login_screen.dart';
import '../items/found_items_screen.dart';
import '../items/report_item_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);

  String getText(bool isArabic, String arabic, String english) {
    return isArabic ? arabic : english;
  }

  Future<void> logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not log out. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void openReportScreen(BuildContext context, String type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportItemScreen(itemType: type),
      ),
    );
  }

  void openNotificationsScreen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const NotificationsScreen(),
      ),
    );
  }

  void openProfileScreen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProfileScreen(),
      ),
    );
  }

  Widget buildActionCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      color: const Color(0xFF142D4D),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 55,
                height: 55,
                decoration: BoxDecoration(
                  color: blue.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  color: orange,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      description,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white54,
                size: 17,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget notificationButton(
    BuildContext context,
    bool isArabic,
    String? uid,
  ) {
    if (uid == null) {
      return IconButton(
        tooltip: getText(isArabic, 'الإشعارات', 'Notifications'),
        onPressed: () => openNotificationsScreen(context),
        icon: const Icon(
          Icons.notifications_none,
          color: Colors.white,
          size: 27,
        ),
      );
    }

    final notificationsStream = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: notificationsStream,
      builder: (context, snapshot) {
        final unreadCount = snapshot.data?.docs
                .where((doc) => doc.data()['isRead'] != true)
                .length ??
            0;

        return IconButton(
          tooltip: getText(isArabic, 'الإشعارات', 'Notifications'),
          onPressed: () => openNotificationsScreen(context),
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(
                Icons.notifications_none,
                color: Colors.white,
                size: 27,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -5,
                  right: -7,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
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

        final userName = user?.displayName?.isNotEmpty == true
            ? user!.displayName!
            : getText(
                isArabic,
                'طالب جامعة العلوم والتكنولوجيا',
                'JUST Student',
              );

        return Scaffold(
          backgroundColor: navy,
          appBar: AppBar(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            elevation: 0,
            title: const Text(
              'BACKIT',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            actions: [
              notificationButton(context, isArabic, user?.uid),
              IconButton(
                tooltip: getText(isArabic, 'تسجيل الخروج', 'Logout'),
                onPressed: () => logout(context),
                icon: const Icon(Icons.logout),
              ),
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
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 15),
                  Center(
                    child: Container(
                      width: 115,
                      height: 115,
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
                            return const Icon(
                              Icons.search,
                              color: blue,
                              size: 55,
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 25),
                  Text(
                    getText(
                      isArabic,
                      'أهلاً وسهلاً، $userName 👋',
                      'Welcome, $userName 👋',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    getText(
                      isArabic,
                      'معاً نساعد بعضنا في العثور على المفقودات داخل الجامعة.',
                      'Together, we help each other find lost items on campus.',
                    ),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    getText(
                      isArabic,
                      'ماذا تريد أن تفعل؟',
                      'What would you like to do?',
                    ),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  buildActionCard(
                    icon: Icons.search,
                    title: getText(
                      isArabic,
                      'أبحث عن غرض مفقود',
                      'Find a Lost Item',
                    ),
                    description: getText(
                      isArabic,
                      'تصفح الأغراض التي تم العثور عليها.',
                      'Browse items that have been found.',
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FoundItemsScreen(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  buildActionCard(
                    icon: Icons.add_box_outlined,
                    title: getText(
                      isArabic,
                      'الإبلاغ عن غرض مفقود',
                      'Report a Lost Item',
                    ),
                    description: getText(
                      isArabic,
                      'أضف بلاغاً عن غرض فقدته.',
                      'Submit a report about an item you lost.',
                    ),
                    onTap: () => openReportScreen(context, 'lost'),
                  ),
                  const SizedBox(height: 12),
                  buildActionCard(
                    icon: Icons.volunteer_activism_outlined,
                    title: getText(
                      isArabic,
                      'الإبلاغ عن غرض تم العثور عليه',
                      'Report a Found Item',
                    ),
                    description: getText(
                      isArabic,
                      'ساعد طالباً آخر في استعادة غرضه.',
                      'Help another student recover their item.',
                    ),
                    onTap: () => openReportScreen(context, 'found'),
                  ),
                  const SizedBox(height: 12),
                  buildActionCard(
                    icon: Icons.person_outline,
                    title: getText(
                      isArabic,
                      'الملف الشخصي',
                      'My Profile',
                    ),
                    description: getText(
                      isArabic,
                      'عرض وتعديل معلومات حسابك.',
                      'View and edit your account information.',
                    ),
                    onTap: () => openProfileScreen(context),
                  ),
                  const SizedBox(height: 25),
                  Center(
                    child: Text(
                      getText(
                        isArabic,
                        'BACKIT - جامعة العلوم والتكنولوجيا الأردنية',
                        'BACKIT - Jordan University of Science and Technology',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
