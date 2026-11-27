
import 'package:flutter/material.dart';

class AppLanguage {
  static final ValueNotifier<bool> isArabic = ValueNotifier<bool>(true);

  static void toggleLanguage() {
    isArabic.value = !isArabic.value;
  }
}
