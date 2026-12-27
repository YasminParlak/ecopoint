import 'package:flutter/material.dart';
import 'theme_controller.dart';

class AppColors {
  static bool get _d => ThemeController.instance.isDark;

  static Color get background => _d ? const Color(0xFF0E1411) : const Color(0xFFF5F7F6);
  static Color get surface => _d ? const Color(0xFF16211B) : const Color(0xFFFFFFFF);
  static Color get overlay => _d ? const Color(0xFF1D2A22) : const Color(0xFFFFFFFF);
  static Color get primaryGreen => _d ? const Color(0xFF4ADE80) : const Color(0xFF22C55E);
  static Color get accentOrange => _d ? const Color(0xFFFFB454) : const Color(0xFFF59E0B);
  static Color get textPrimary => _d ? const Color(0xFFE9F2EC) : const Color(0xFF182420);
  static Color get textSecondary => _d ? const Color(0xFF9FB4A7) : const Color(0xFF6B7A72);
  static Color get divider => _d ? const Color(0xFF25342C) : const Color(0xFFE4EBE6);
  static Color get chipBackground => _d ? const Color(0xFF203028) : const Color(0xFFE8F5EE);
  static Color get success => primaryGreen;
  static Color get warning => accentOrange;
  static Color get error => _d ? const Color(0xFFFF7B72) : const Color(0xFFEF4444);
  static Color get info => _d ? const Color(0xFF6CB8FF) : const Color(0xFF3B82F6);
}
/// Цветовая палитра приложения EcoPoint
