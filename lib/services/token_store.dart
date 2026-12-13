import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Menyimpan token masuk di penyimpanan aman perangkat supaya pengguna tidak
/// perlu login ulang setiap aplikasi dibuka (fitur "Ingat saya").
/// Semua kegagalan penyimpanan diabaikan: aplikasi tetap jalan, hanya saja
/// pengguna diminta login lagi.
class TokenStore {
  TokenStore._();

  static const _key = 'auth_token';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<void> save(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (e) {
      debugPrint('TokenStore.save gagal: $e');
    }
  }

  static Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (e) {
      debugPrint('TokenStore.read gagal: $e');
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (e) {
      debugPrint('TokenStore.clear gagal: $e');
    }
  }
}
