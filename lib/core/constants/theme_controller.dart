import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  ThemeMode mode = ThemeMode.light;
  bool get isDark => mode == ThemeMode.dark;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    mode = (p.getString('theme_mode') ?? 'light') == 'dark' ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode m) async {
    mode = m;
    notifyListeners();
    (await SharedPreferences.getInstance()).setString('theme_mode', m.name);
  }
}