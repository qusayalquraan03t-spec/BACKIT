import 'package:cloud_firestore/cloud_firestore.dart';
//import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_language.dart';
import '../reports/report_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const Color navy = Color(0xFF0B1F3A);
  static const Color blue = Color(0xFF1556A8);
  static const Color orange = Color(0xFFF5A623);

  final TextEditingController _searchController = TextEditingController();

  String _selectedType = 'all';
  String _selectedCategory = 'all';

  final List<String> _categories = [
    'all',
    'Electronics',
    'Books',
    'Clothing',
    'Accessories',
    'ID Cards',
    'Keys',
    'Bags',
    'Other',
  ];

  String tr(bool ar, String arabic, String english) {
    return ar ? arabic : english;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String categoryName(String category, bool ar) {
    const names = {
      'all': ['جميع التصنيفات', 'All Categories'],
      'Electronics': ['إلكترونيات', 'Electronics'],
      'Books': ['كتب', 'Books'],
      'Clothing': ['ملابس', 'Clothing'],
      'Accessories': ['إكسسوارات', 'Accessories'],
      'ID Cards': ['بطاقات شخصية', 'ID Cards'],
      'Keys': ['مفاتيح', 'Keys'],
      'Bags': ['حقائب', 'Bags'],
      'Other': ['أخرى', 'Other'],
    };

    final values = names[category] ?? [category, category];
    return ar ? values[0] : values[1];
  }

  String typeName(String type, bool ar) {
    if (type == 'lost') return tr(ar, 'مفقود', 'Lost');
    if (type == 'found') return tr(ar, 'موجود', 'Found');
    return tr(ar, 'الكل', 'All');
  }

  Color typeColor(String type) {
    return type == 'lost' ? Colors.redAccent : Colors.green;
  }

  bool matchesSearch(Map<String, dynamic> data, String query) {
    if (query.isEmpty) return true;

    final title = (data['title'] ?? '').toString().toLowerCase();
    final description =
        (data['description'] ?? '').toString().toLowerCase();
    final location = (data['location'] ?? '').toString().toLowerCase();
    final category = (data['category'] ?? '').toString().toLowerCase();

    return title.contains(query) ||
        description.contains(query) ||
        location.contains(query) ||
        category.contains(query);
  }

  String formatDate(dynamic value, bool ar) {
    if (value is! Timestamp) {
      return tr(ar, 'تاريخ غير محدد', 'Date unavailable');
    }

    final date = value.toDate();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return '$day/$month/$year';
  }

  void openDetails(String itemId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReportDetailsScreen(itemId: itemId),
      ),
    );
  }

  Widget buildFilterButton({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: orange,
        backgroundColor: const Color(0xFF142D4D),
        labelStyle: TextStyle(
          color: selected ? navy : Colors.white,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(
          color: selected ? orange : Colors.white12,
        ),
      ),
    );
  }

  Widget buildItemCard(
    Map<String, dynamic> data,
    String itemId,
    bool ar,
  ) {
    final title = (data['title'] ?? '').toString();
    final description = (data['description'] ?? '').toString();
    final location = (data['location'] ?? '').toString();
    final category = (data['category'] ?? 'Other').toString();
    final type = (data['type'] ?? 'found').toString();
    final imageUrl = (data['imageUrl'] ?? '').toString();

    final itemColor = typeColor(type);

    return Card(
      color: const Color(0xFF142D4D),
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openDetails(itemId),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                height: 175,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return _imagePlaceholder(
                    height: 175,
                    loading: true,
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return _imagePlaceholder(height: 175);
                },
              )
            else
              _imagePlaceholder(height: 175),
            Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: itemColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          typeName(type, ar),
                          style: TextStyle(
                            color: itemColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          categoryName(category, ar),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: orange,
                        size: 17,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          location.isEmpty
                              ? tr(ar, 'موقع غير محدد', 'Location not specified')
                              : location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: Colors.white54,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        formatDate(data['createdAt'], ar),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        tr(ar, 'عرض التفاصيل', 'View Details'),
                        style: const TextStyle(
                          color: orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        ar ? Icons.arrow_back : Icons.arrow_forward,
                        color: orange,
                        size: 16,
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

  Widget _imagePlaceholder({
    double height = 150,
    bool loading = false,
  }) {
    return Container(
      height: height,
      width: double.infinity,
      color: blue.withValues(alpha: 0.2),
      child: Center(
        child: loading
            ? const CircularProgressIndicator(color: orange)
            : const Icon(
                Icons.inventory_2_outlined,
                color: orange,
                size: 50,
              ),
      ),
    );
  }

  Widget _emptyResults(bool ar) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_off,
              color: Colors.white38,
              size: 65,
            ),
            const SizedBox(height: 15),
            Text(
              tr(
                ar,
                'لا توجد نتائج مطابقة للبحث.',
                'No matching results found.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                ar,
                'جرّب تغيير كلمات البحث أو الفلاتر.',
                'Try changing your search or filters.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 12,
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
      builder: (context, ar, child) {
        return Scaffold(
          backgroundColor: navy,
          appBar: AppBar(
            backgroundColor: navy,
            foregroundColor: Colors.white,
            elevation: 0,
            title: Text(tr(ar, 'البحث', 'Search')),
            actions: [
              TextButton(
                onPressed: AppLanguage.toggleLanguage,
                child: Text(
                  ar ? 'EN' : 'عربي',
                  style: const TextStyle(
                    color: orange,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: tr(
                      ar,
                      'ابحث عن غرض مفقود أو موجود...',
                      'Search for a lost or found item...',
                    ),
                    hintStyle: const TextStyle(
                      color: Colors.white54,
                      fontSize: 13,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: orange,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white70,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFF142D4D),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  children: [
                    buildFilterButton(
                      label: tr(ar, 'الكل', 'All'),
                      selected: _selectedType == 'all',
                      onTap: () => setState(() => _selectedType = 'all'),
                    ),
                    buildFilterButton(
                      label: tr(ar, 'مفقود', 'Lost'),
                      selected: _selectedType == 'lost',
                      onTap: () => setState(() => _selectedType = 'lost'),
                    ),
                    buildFilterButton(
                      label: tr(ar, 'موجود', 'Found'),
                      selected: _selectedType == 'found',
                      onTap: () => setState(() => _selectedType = 'found'),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  children: _categories.map((category) {
                    return buildFilterButton(
                      label: categoryName(category, ar),
                      selected: _selectedCategory == category,
                      onTap: () {
                        setState(() {
                          _selectedCategory = category;
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('items')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    // عرض الخطأ الحقيقي القادم من Firebase
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(25),
                          child: SingleChildScrollView(
                            child: Text(
                              snapshot.error.toString(),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.redAccent,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: orange),
                      );
                    }

                    final query =
                        _searchController.text.trim().toLowerCase();

                    final documents = snapshot.data?.docs ?? [];

                    final filtered = documents.where((doc) {
                      final data = doc.data();

                      final status =
                          (data['status'] ?? 'active').toString();

                      if (status != 'active') {
                        return false;
                      }

                      final type = (data['type'] ?? '').toString();
                      final category =
                          (data['category'] ?? 'Other').toString();

                      if (_selectedType != 'all' &&
                          type != _selectedType) {
                        return false;
                      }

                      if (_selectedCategory != 'all' &&
                          category != _selectedCategory) {
                        return false;
                      }

                      return matchesSearch(data, query);
                    }).toList();

                    if (filtered.isEmpty) {
                      return _emptyResults(ar);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(18, 5, 18, 25),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final doc = filtered[index];

                        return buildItemCard(
                          doc.data(),
                          doc.id,
                          ar,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}