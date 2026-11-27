
import 'package:flutter/material.dart';

import '../items/report_item_screen.dart';

class AddReportScreen extends StatelessWidget {
  final String itemType;

  const AddReportScreen({
    super.key,
    required this.itemType,
  });

  @override
  Widget build(BuildContext context) {
    return ReportItemScreen(
      itemType: itemType,
    );
  }
}
