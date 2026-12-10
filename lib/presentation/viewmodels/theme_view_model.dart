import 'package:flutter/material.dart';

/// ViewModel untuk mengelola mode tema (terang/gelap).
/// Menggunakan ChangeNotifier agar seluruh widget tree bisa rebuild
/// saat mode tema berubah.
class ThemeViewModel extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;

  bool get isDark => _themeMode == ThemeMode.dark;

  /// Toggle antara mode terang dan gelap.
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  /// Set mode tema secara langsung.
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }
}
