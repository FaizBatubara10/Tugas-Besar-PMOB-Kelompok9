import 'package:flutter/foundation.dart';

import 'package:unand_space/services/api_service.dart';

/// Logic form ubah kata sandi (validasi + state tampil/sembunyi).
/// Sandi diubah lewat backend (PUT /users/me/password).
class ChangePasswordViewModel extends ChangeNotifier {
  static const int minLength = 8;

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSaving = false;
  bool _disposed = false;

  bool get obscureOld => _obscureOld;
  bool get obscureNew => _obscureNew;
  bool get obscureConfirm => _obscureConfirm;
  bool get isSaving => _isSaving;

  void toggleOld() {
    _obscureOld = !_obscureOld;
    _notify();
  }

  void toggleNew() {
    _obscureNew = !_obscureNew;
    _notify();
  }

  void toggleConfirm() {
    _obscureConfirm = !_obscureConfirm;
    _notify();
  }

  String? validateOld(String? value) {
    if (value == null || value.isEmpty) return 'Kata sandi lama wajib diisi';
    return null;
  }

  String? validateNew(String? value, String oldPassword) {
    if (value == null || value.isEmpty) return 'Kata sandi baru wajib diisi';
    if (value.length < minLength) {
      return 'Kata sandi baru minimal $minLength karakter';
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(value);
    final hasDigit = RegExp(r'\d').hasMatch(value);
    if (!hasLetter || !hasDigit) {
      return 'Kata sandi harus mengandung huruf dan angka';
    }
    if (value == oldPassword) {
      return 'Kata sandi baru tidak boleh sama dengan yang lama';
    }
    return null;
  }

  String? validateConfirm(String? value, String newPassword) {
    if (value == null || value.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (value != newPassword) return 'Konfirmasi kata sandi tidak cocok';
    return null;
  }

  /// Kirim perubahan sandi ke server. Melempar [ApiException] jika gagal
  /// (mis. sandi lama salah).
  Future<void> save({
    required String oldPassword,
    required String newPassword,
  }) async {
    _isSaving = true;
    _notify();
    try {
      await ApiService.instance.put('/users/me/password', body: {
        'old_password': oldPassword,
        'new_password': newPassword,
      });
    } finally {
      _isSaving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}